#!/usr/bin/env python3
"""Times a client's voice work for each 20 ms audio block: one microphone encode, and six talkers
decoded and mixed, in four modes.

  voice_perf/run.py --out DIR [--binary FILE] [--rounds N] [--blocks N] [--cpu N]

Two packets in every ten are lost, except in `talk`. `conceal` is the game's own playout.
`neural-plc` and `dred` force one neural recovery path. Exits 1 when a block takes 20 ms, a paced
block ends after its deadline, or two runs of one mode produce different sound.
"""
import argparse
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
MODES = ("talk", "conceal", "neural-plc", "dred")
BLOCK_NS = 20_000_000


def percentile(values, percent):
    ordered = sorted(values)
    return ordered[max(0, -(-percent * len(ordered) // 100) - 1)] / 1e6


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--binary", type=Path, help="a built program, instead of building one")
    parser.add_argument("--hirsel", default=os.environ.get("HIRSEL", "hirsel"))
    parser.add_argument("--package-store", default=".store")
    parser.add_argument("--rounds", type=int, default=3, help="unpaced rounds of each mode")
    parser.add_argument("--blocks", type=int, default=500)
    parser.add_argument("--cpu", type=int, help="run on this CPU alone")
    args = parser.parse_args()
    args.out.mkdir(parents=True)
    binary = args.binary
    if binary is None:
        binary = (args.out / "voice_blocks").resolve()
        subprocess.run([args.hirsel, "build", "voice_perf", "--release", "--locked", "--package-store",
                        args.package_store, "-o", str(binary)], cwd=HERE.parent, check=True)
    pin = None if args.cpu is None else lambda: os.sched_setaffinity(0, {args.cpu})
    failures = []
    print(f"{'mode':12} round  {'p50':>6} {'p99':>6} {'worst':>6} ms  lost p50  worst  encode p50  >=20ms  late")
    for mode in MODES:
        ended = set()
        for name in [*map(str, range(1, args.rounds + 1)), "paced"]:
            command = [str(binary.resolve()), mode, str(args.blocks), *(["--paced"] if name == "paced" else [])]
            done = subprocess.run(command, stdout=subprocess.PIPE, text=True, preexec_fn=pin)
            (args.out / f"{mode}.{name}.txt").write_text(done.stdout)
            lines = [line.split() for line in done.stdout.splitlines()]
            blocks = [list(map(int, line[1:])) for line in lines if line[0] == "block"]
            if done.returncode != 0 or len(blocks) != args.blocks or lines[-1][0] != "done":
                sys.exit(f"FAIL {mode} {name}: exit {done.returncode} after {len(blocks)} blocks")
            ended.add(" ".join(lines[-1]))
            wall = [row[3] for row in blocks]
            lost = [row[3] for row in blocks if row[1]] or [0]
            slow, late = sum(ns >= BLOCK_NS for ns in wall), sum(row[4] > 0 for row in blocks)
            print(f"{mode:12} {name:5}  {percentile(wall, 50):6.2f} {percentile(wall, 99):6.2f} {max(wall) / 1e6:6.2f}"
                  f"     {percentile(lost, 50):8.2f} {max(lost) / 1e6:6.2f} {percentile([row[2] for row in blocks], 50):11.2f}"
                  f" {slow:7} {late:5}")
            if slow or late:
                failures.append(f"{mode} {name}: {slow} blocks took 20 ms or more and {late} ended late")
        if len(ended) != 1:
            failures.append(f"{mode}: the rounds produced different sound: {ended}")
    for failure in failures:
        print(f"FAIL {failure}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
