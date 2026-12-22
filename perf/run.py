#!/usr/bin/env python3
"""Ramshoot's performance workload: build it, run it, check it, report it, compare it.

  perf/run.py check --out DIR [--against RUN]   everything, from the repository
  perf/run.py bundle DIR                        build a directory that runs on another machine
  perf/run.py run --bundle DIR --out DIR        run and check a bundle
              [--beside BUNDLE]                 alternating with another build, and compare the two
  perf/run.py compare BASELINE CANDIDATE        compare two finished runs

Read BENCH-254.md before trusting a number.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import statistics
import subprocess
import sys
import tempfile
import time

HERE = Path(__file__).resolve().parent
BUDGET_NS = 1_000_000_000 / 120
SEED = 14145
PROGRAMS = {"server_ticks": "perf", "bench_254": "bench_254"}
# Each simulation is digested once and timed in each of its modes.
SIMULATIONS = {
    "server-64": ("server_ticks", ["--bots", "64", "--shards", "8", "--seed", str(SEED)], 2400),
    "server-253": ("server_ticks", ["--bots", "253", "--shards", "8", "--seed", str(SEED)], 2400),
    "bench-254": ("bench_254", ["--shards", "8"], 600),
}
WORKLOADS = {
    "server-64-paced": ("server-64", ["--paced"]),
    "server-64-unpaced": ("server-64", []),
    "server-253-paced": ("server-253", ["--paced"]),
    "server-253-unpaced": ("server-253", []),
    "bench-254-unpaced": ("bench-254", []),
}
# A slower median round fails above these ratios. BENCH-254.md gives the run-to-run spread they
# are set from.
LIMITS = {"p50_ns": 1.05, "p99_ns": 1.10}
CYCLES_LIMIT = 1.02
# Wall times compare only between runs whose effective clocks were this close.
CLOCK_TOLERANCE = 0.03
# A timed program shares the machine with less than this many busy CPUs' worth of other work.
OTHER_CPUS_LIMIT = 0.25
# How many measurements that shared the machine one run may repeat, so a busy one still ends.
REPEATS = 6
# Two equal builds agree on which is slower in five pairs out of five 1 time in 16.
PAIRS = 5
SAME_MACHINE = ("host", "cpu", "cpus", "kernel", "governor", "turbo")
DRAM = "uncore_imc_free_running/data_read/,uncore_imc_free_running/data_write/"
PROCESS = "task-clock,instructions,cycles,cache-misses,page-faults,context-switches"


class Failure(Exception):
    """The workload ran and its result is not acceptable."""


class Inconclusive(Failure):
    """The timings say nothing about the build, neither for it nor against it."""


def percentile(values, percent):
    """Nearest rank over the whole run's per-tick samples."""
    ordered = sorted(values)
    return ordered[max(0, -(-percent * len(ordered) // 100) - 1)]


def parse_output(text, ticks):
    """One program's stdout as (tick rows, digest rows by tick, totals)."""
    sections, columns, rows, digests, done = None, None, [], {}, None
    for line in text.splitlines():
        kind, *fields = line.split()
        if kind == "sections":
            sections = fields
        elif kind == "columns":
            columns = fields
        elif kind == "tick":
            rows.append(dict(zip(columns, map(int, fields), strict=True)))
        elif kind == "digest":
            words = [None if word == "-" else int(word) >> 32 for word in fields[1:]]
            digests[int(fields[0])] = dict(zip(sections, words, strict=True))
        elif kind == "done":
            done = dict(field.split("=") for field in fields)
        else:
            raise Failure(f"unexpected output: {line}")
    if done is None or [row["tick"] for row in rows] != list(range(1, ticks + 1)):
        raise Failure(f"incomplete run: {len(rows)} of {ticks} ticks")
    return rows, digests, {key: int(value) for key, value in done.items()}


def write_digests(path, digests):
    sections = list(next(iter(digests.values())))
    lines = [" ".join(["tick", *sections])]
    for tick, words in sorted(digests.items()):
        lines.append(" ".join([str(tick), *(f"{words[name]:08x}" for name in sections)]))
    path.write_text("\n".join(lines) + "\n")


def read_digests(path):
    header, *lines = path.read_text().splitlines()
    sections = header.split()[1:]
    digests = {}
    for line in lines:
        tick, *words = line.split()
        digests[int(tick)] = dict(zip(sections, (int(word, 16) for word in words), strict=True))
    return digests


def compare_digests(name, reference, candidate):
    """Raises naming the first tick, and its sections, where the two simulations differ."""
    for tick in sorted(reference.keys() | candidate.keys()):
        if tick not in reference or tick not in candidate:
            side = "the reference" if tick not in reference else "this run"
            raise Failure(f"simulation {name}: {side} has no tick {tick}")
        want, got = reference[tick], candidate[tick]
        if want.keys() != got.keys():
            raise Failure(f"simulation {name}: the digests cover different state; record a new reference")
        differing = [section for section in want if want[section] != got[section]]
        if differing:
            raise Failure(f"simulation {name}: first differs at tick {tick} in {', '.join(differing)}")


def summarize(rows, totals, rss_kib, others):
    wall = [row["wall_ns"] for row in rows]
    summary = {
        "ticks": len(rows),
        "p50_ns": percentile(wall, 50),
        "p95_ns": percentile(wall, 95),
        "p99_ns": percentile(wall, 99),
        "worst_ns": max(wall),
        "worst_tick": 1 + wall.index(max(wall)),
        "ticks_over_budget": sum(value > BUDGET_NS for value in wall),
        "ticks_per_second": round(len(rows) * 1e9 / totals.get("ran_ns", sum(wall)), 2),
        "peak_rss_kib": rss_kib,
        "other_cpus": others,
        "phase_mean_ns": {
            name: round(statistics.fmean(row[name] for row in rows))
            for name in rows[0]
            if name.endswith("_ns") and name not in ("started_ns", "wall_ns", "late_ns")
        },
    }
    if any(row.get("late_ns") for row in rows):
        summary["deadline_misses"] = sum(row["late_ns"] > 0 for row in rows)
        summary["worst_lateness_ns"] = max(row["late_ns"] for row in rows)
    return summary


def read(path, default="unknown"):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return default


def cpu_list(cpus):
    return ",".join(map(str, sorted(cpus)))


def parse_cpus(text):
    cpus = set()
    for part in text.split(","):
        first, _, last = part.partition("-")
        cpus.update(range(int(first), int(last or first) + 1))
    return cpus


def machine(cpus):
    model = next(
        (line.split(":")[1].strip() for line in read("/proc/cpuinfo").splitlines() if line.startswith("model name")),
        platform.processor(),
    )
    return {
        "host": platform.node(),
        "cpu": model,
        "cpus": cpu_list(cpus),
        "kernel": platform.release(),
        "governor": read(f"/sys/devices/system/cpu/cpu{min(cpus)}/cpufreq/scaling_governor"),
        "turbo": {"0": "on", "1": "off"}.get(read("/sys/devices/system/cpu/intel_pstate/no_turbo"), "unknown"),
        "load1_at_start": os.getloadavg()[0],
    }


def cgroup_cpu_seconds():
    """CPU time of every process on the machine, including those that have exited."""
    found = [read(path) for path in Path("/sys/fs/cgroup").glob("*/cpu.stat")]
    if not found:
        raise Failure("no cgroup v2 CPU accounting: other processes' CPU use is unknown")
    return sum(int(text.split()[1]) for text in found if text.startswith("usage_usec")) / 1e6


def execute(command, cpus, stdout):
    """Runs one program on `cpus` with its rows in a file. Returns its peak RSS, the CPU seconds
    other processes used meanwhile, and how long it ran."""
    with open(stdout, "wb") as rows, tempfile.TemporaryFile("w+") as errors:
        before, began = cgroup_cpu_seconds(), time.monotonic()
        child = subprocess.Popen(command, stdout=rows, stderr=errors, preexec_fn=lambda: os.sched_setaffinity(0, cpus))
        _, status, usage = os.wait4(child.pid, 0)
        child.returncode = os.waitstatus_to_exitcode(status)
        others = cgroup_cpu_seconds() - before - usage.ru_utime - usage.ru_stime
        elapsed = time.monotonic() - began
        errors.seek(0)
        said = [line.strip() for line in errors if line.strip()][:4] or read(stdout).splitlines()[-1:]
    if child.returncode != 0:
        raise Failure(f"{Path(command[0]).name} exited {child.returncode}: {' | '.join(said)}")
    return usage.ru_maxrss, max(0.0, others), elapsed


def undisturbed(what, measure, spare):
    """`measure` returns a result, the CPU seconds other processes used and how long it ran. The
    first result that did not share the machine, or the last one, and its other busy CPUs. Only
    the other processes decide a repeat, never the timing. `spare` holds the run's repeats left."""
    while True:
        result, others, elapsed = measure()
        busy = others / elapsed
        if busy <= OTHER_CPUS_LIMIT or next(spare, None) is None:
            return result, busy
        print(f"{what} ran beside {busy:.2f} busy CPUs: repeating it", file=sys.stderr)


def program(bundle, simulation, ticks=None):
    name, args, full = SIMULATIONS[simulation]
    count = full if ticks is None else ticks
    return [str(bundle / "bin" / name), *args, "--ticks", str(count)], count


def count_events(prefix, command, cpus, out):
    """Machine-wide DRAM bytes and this program's own counters for one run, then the CPU seconds
    other processes used and how long it ran."""
    machine_wide, own = out / "dram.csv", out / "process.csv"
    nested = [
        *prefix, "perf", "stat", "-a", "-x,", "-o", str(machine_wide), "-e", DRAM, "--",
        "perf", "stat", "-x,", "-o", str(own), "-e", PROCESS, "--", *command,
    ]
    _, others, elapsed = execute(nested, cpus, out / "counted.txt")
    counts = {}
    for path in (machine_wide, own):
        for line in path.read_text().splitlines():
            fields = line.split(",")
            if len(fields) < 3:
                continue
            value, unit, event = fields[:3]
            # A hybrid CPU counts one event per core type, and a type the program never ran on is
            # "not counted".
            try:
                amount = 0.0 if value == "<not counted>" else float(value)
            except ValueError:
                raise Failure(f"perf did not count {event}: {value}") from None
            name = event.strip("/").split("/")[1] if "/" in event else event
            counts[name] = counts.get(name, 0.0) + amount * (2**20 if unit == "MiB" else 1)
    if not counts.get("instructions") or not counts.get("data_read"):
        raise Failure("perf counted no instructions or no DRAM reads")
    return counts, others, elapsed


def count_per_tick(bundle, simulation, out, cpus, prefix):
    """DRAM bytes, instructions, cycles and more for one tick, without the cost of opening the
    match, and the clock the program ran at. Then the CPU seconds other processes used and how long
    both runs took: judged alone, the empty one can last 50 ms, where a single login elsewhere looks
    like a third of a CPU."""
    empty, _ = program(bundle, simulation, ticks=0)
    whole, ticks = program(bundle, simulation)
    setup, *beside_setup = count_events(prefix, empty, cpus, out)
    total, *beside_total = count_events(prefix, whole, cpus, out)
    per_tick = {name: (total[name] - setup[name]) / ticks for name in total}
    # perf reports task-clock in milliseconds.
    clock_mhz = per_tick["cycles"] / (per_tick.pop("task-clock") * 1e3)
    counted = {**{name: round(value) for name, value in per_tick.items()}, "clock_mhz": round(clock_mhz)}
    return counted, *map(sum, zip(beside_setup, beside_total))


def query(hirsel, what, profile, *options):
    ran = subprocess.run([hirsel, "prof", what, str(profile), *options], capture_output=True, text=True)
    if ran.returncode != 0:
        raise Failure(f"hirsel prof {what} exited {ran.returncode}: {' | '.join(ran.stderr.split(chr(10))[-4:])}")
    return json.loads(ran.stdout)


def self_time(hirsel, profile):
    """Each function's share of the CPU cycles. Only the sampled instruction decides it, so lost or
    unresolved samples spoil it and truncated caller stacks do not."""
    top = query(hirsel, "top", profile, "--limit", "1024")
    quality, rows = top["quality"], top["result"]["rows"]
    lost, unresolved = quality["lost_fraction"], quality["unresolved_fraction"]
    if not quality["samples_total"] or lost > 0.01 or unresolved > 0.01:
        raise Failure(f"{quality['samples_total']} samples, {lost:.1%} lost and {unresolved:.1%} unresolved")
    total = sum(int(row["self_total"]) for row in rows)
    return {
        "samples": quality["samples_total"],
        "warnings": quality["warnings"],
        "self_time": {row["function"]: round(int(row["self_total"]) / total, 4) for row in rows[:15]},
    }


def attribution(hirsel, store, out):
    """CPU cost centres from `hirsel prof`, or why there are none."""
    costs = {}
    for simulation, (name, args, ticks) in SIMULATIONS.items():
        profile = out / f"{simulation}.hprof"
        command = [
            hirsel, "prof", "run", PROGRAMS[name], "--package-store", store, "--release", "--out", str(profile),
            "--", *args, "--ticks", str(ticks),
        ]
        ran = subprocess.run(command, cwd=HERE.parent, capture_output=True, text=True)
        try:
            if ran.returncode != 0:
                said = [line for line in ran.stderr.splitlines() if line.strip()][-3:]
                raise Failure(f"hirsel prof run exited {ran.returncode}: {' | '.join(said)}")
            costs[simulation] = self_time(hirsel, profile)
        except Failure as failure:
            return {"unavailable": f"{simulation}: {failure}"}
    return costs


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def git(*args):
    return subprocess.run(["git", *args], cwd=HERE.parent, capture_output=True, text=True, check=True).stdout.strip()


def build_bundle(out, hirsel, store):
    out.mkdir(parents=True)
    (out / "bin").mkdir()
    commands = {}
    for name, member in PROGRAMS.items():
        built = ["build", member, "--release", "--locked", "--package-store", store]
        subprocess.run([hirsel, *built, "-o", str(out / "bin" / name)], cwd=HERE.parent, check=True)
        commands[name] = " ".join(["hirsel", *built])
    shutil.copy(HERE / "run.py", out)
    shutil.copytree(HERE / "reference", out / "reference")
    kit = Path(shutil.which(hirsel) or hirsel).resolve()
    version = subprocess.run([hirsel, "--version"], capture_output=True, text=True, check=True).stdout.split("\n")
    identity = {
        "source": git("rev-parse", "HEAD"),
        "source_modified": bool(git("status", "--porcelain", "--", "*.hirsel", "*.hdata", "hirsel.lock")),
        "compiler_revision": read(kit.parent / "revision"),
        "compiler": next((line.split()[1] for line in version if line.startswith("compiler ")), "unknown"),
        "build": commands,
        "programs": {name: sha256(out / "bin" / name) for name in PROGRAMS},
    }
    (out / "identity.json").write_text(json.dumps(identity, indent=2) + "\n")


def run_bundles(sides, rounds, cpus, prefix, record):
    """Runs one bundle, or two alternating, and returns a result for each `(bundle, out)`. Whatever
    changes on the machine during the run then reaches both, so only a run of one bundle repeats a
    round that shared the machine."""
    results = []
    for bundle, out in sides:
        out.mkdir(parents=True)
        result = {
            "build": json.loads((bundle / "identity.json").read_text()),
            "machine": machine(cpus),
            "started": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            "workloads": {name: {"simulation": sim, "rounds": []} for name, (sim, _) in WORKLOADS.items()},
            "counters": {name: {"rounds": []} for name in SIMULATIONS},
        }
        for name, digest in result["build"]["programs"].items():
            if sha256(bundle / "bin" / name) != digest:
                raise Failure(f"{name} is not the program the bundle's identity names")
        results.append(result)
    spare = iter(range(REPEATS if len(sides) == 1 else 0))
    # The side that goes first changes every time.
    turns = [list(zip(sides, results)), list(zip(sides, results))[::-1]]
    for index in range(rounds):
        for workload, (simulation, mode) in WORKLOADS.items():
            for (bundle, out), result in turns[index % 2]:
                command, ticks = program(bundle, simulation)
                raw = out / f"{workload}.{index + 1}.txt"
                rss, busy = undisturbed(
                    f"{workload} round {index + 1}", lambda: execute([*command, *mode], cpus, raw), spare
                )
                rows, digests, totals = parse_output(raw.read_text(), ticks)
                measured = result["workloads"][workload]
                measured["rounds"].append(summarize(rows, totals, rss, round(busy, 3)))
                measured.setdefault("final", []).append(digests[ticks])
                measured["totals"] = {key: value for key, value in totals.items() if key != "ran_ns"}
        for simulation in SIMULATIONS:
            for (bundle, out), result in turns[index % 2]:
                if "unavailable" in result["counters"]:
                    continue
                scratch = out / "counters"
                scratch.mkdir(exist_ok=True)
                try:
                    counted, busy = undisturbed(
                        f"{simulation} counters round {index + 1}",
                        lambda: count_per_tick(bundle, simulation, scratch, cpus, prefix),
                        spare,
                    )
                except (Failure, OSError) as error:
                    result["counters"] = {"unavailable": str(error)}
                    continue
                result["counters"][simulation]["rounds"].append({**counted, "other_cpus": round(busy, 3)})
    for (bundle, out), result in turns[0]:
        result["load1_at_end"] = os.getloadavg()[0]
        result["simulation_judged"] = not record
        result["simulation_failures"] = check_simulations(bundle, out, result, cpus, record)
        save(out, result)
    return results


def check_simulations(bundle, out, result, cpus, record):
    """Digests every simulation, and returns how the timed runs or the reference disagree."""
    failures = []
    for simulation in SIMULATIONS:
        command, ticks = program(bundle, simulation)
        raw = out / f"{simulation}.digests.raw"
        execute([*command, "--digest"], cpus, raw)
        _, digests, _ = parse_output(raw.read_text(), ticks)
        raw.unlink()
        write_digests(out / f"{simulation}.digests", digests)
        for workload, measured in result["workloads"].items():
            if measured["simulation"] != simulation:
                continue
            # A timed run digests only its last tick, outside the timed ticks.
            for number, final in enumerate(measured.pop("final"), 1):
                known = {name: word for name, word in final.items() if word is not None}
                if any(digests[ticks][name] != word for name, word in known.items()):
                    failures.append(f"simulation {workload}: timed round {number} ended in another state than the digested run")
        if record:
            continue
        try:
            compare_digests(simulation, read_digests(bundle / "reference" / f"{simulation}.digests"), digests)
        except Failure as failure:
            failures.append(str(failure))
    return failures


def save(out, result):
    (out / "run.json").write_text(json.dumps(result, indent=2) + "\n")


def load_run(path):
    path = Path(path)
    return json.loads((path / "run.json" if path.is_dir() else path).read_text())


def interference(result):
    """The rounds that shared the machine with too much other work."""
    measured = {**result["workloads"]}
    if "unavailable" not in result["counters"]:
        measured |= {f"{name} counters": counted for name, counted in result["counters"].items()}
    return [
        f"{name} round {number} ran beside {row['other_cpus']:.2f} busy CPUs"
        for name, rounds in measured.items()
        for number, row in enumerate(rounds["rounds"], 1)
        if row["other_cpus"] > OTHER_CPUS_LIMIT
    ]


def measures(baseline, candidate, simulation):
    """The judged measures of one simulation: name, each side's rounds, unit, scale and limit."""
    before, after = (
        [row["cycles"] for row in run["counters"][simulation]["rounds"]] for run in (baseline, candidate)
    )
    yield f"{simulation} cycles", before, after, "million a tick", CYCLES_LIMIT
    for workload, measured in candidate["workloads"].items():
        if measured["simulation"] != simulation:
            continue
        for metric, limit in LIMITS.items():
            before, after = (
                [row[metric] for row in run["workloads"][workload]["rounds"]] for run in (baseline, candidate)
            )
            yield f"{workload} {metric[:-3]}", before, after, "ms", limit


def clock(run, simulation):
    return statistics.median(row["clock_mhz"] for row in run["counters"][simulation]["rounds"])


def require_counters(baseline, candidate):
    for side, run in (("baseline", baseline), ("candidate", candidate)):
        if "unavailable" in run["counters"]:
            raise Inconclusive(f"the {side} has no clock or cycles: {run['counters']['unavailable']}")


def compare_timing(baseline, candidate):
    """Judges the median rounds of two separate runs. Lines describing the comparison, its
    failures, and what it could not judge."""
    for field in SAME_MACHINE:
        if baseline["machine"][field] != candidate["machine"][field]:
            raise Inconclusive(
                f"{field} is {candidate['machine'][field]}, the baseline's is {baseline['machine'][field]}"
            )
    for side, run in (("baseline", baseline), ("candidate", candidate)):
        if disturbed := interference(run):
            raise Inconclusive(f"the {side} is invalid: {'; '.join(disturbed)}")
    require_counters(baseline, candidate)
    lines, failures, unjudged = [], [], []
    for simulation in candidate["counters"]:
        was, now = clock(baseline, simulation), clock(candidate, simulation)
        comparable = abs(now / was - 1) <= CLOCK_TOLERANCE
        if not comparable:
            unjudged.append(f"{simulation} ran at {now} MHz, the baseline at {was}; run both with --beside")
        for name, before, after, unit, limit in measures(baseline, candidate, simulation):
            if unit == "ms" and not comparable:
                continue
            before, after = statistics.median(before) / 1e6, statistics.median(after) / 1e6
            text = f"{name} {before:.3f} -> {after:.3f} {unit} ({after / before:.3f}x, limit {limit:.2f}x)"
            lines.append(text)
            if after / before > limit:
                failures.append(f"timing {text}")
    return lines, failures, unjudged


def compare_pairs(baseline, candidate):
    """Judges two builds that ran in turn, one ratio for each pair of rounds. Other work and a
    drifting clock reach both sides and scatter the ratios, so a measure is judged only when every
    pair falls on the same side of its limit."""
    require_counters(baseline, candidate)
    lines, failures, unjudged = [], [], []
    for simulation in candidate["counters"]:
        lines.append(f"{simulation} clock {clock(baseline, simulation)} -> {clock(candidate, simulation)} MHz")
        for name, before, after, unit, limit in measures(baseline, candidate, simulation):
            ratios = sorted(new / old for old, new in zip(before, after, strict=True))
            text = (
                f"{name} {statistics.median(before) / 1e6:.3f} -> {statistics.median(after) / 1e6:.3f} {unit}"
                f" ({statistics.median(ratios):.3f}x, {len(ratios)} pairs from {ratios[0]:.3f}x to"
                f" {ratios[-1]:.3f}x, limit {limit:.2f}x)"
            )
            lines.append(text)
            if len(ratios) < PAIRS:
                unjudged.append(f"{name} has {len(ratios)} pairs and needs {PAIRS}")
            elif ratios[0] > limit:
                failures.append(f"timing {text}")
            elif ratios[-1] > limit:
                unjudged.append(f"{name} pairs fall on both sides of the limit: {ratios[0]:.3f}x to {ratios[-1]:.3f}x")
    return lines, failures, unjudged


def report(result):
    build, host = result["build"], result["machine"]
    modified = " with uncommitted changes" if build["source_modified"] else ""
    print(f"source {build['source']}{modified}")
    print(f"compiler {build['compiler_revision']} ({build['compiler']})")
    print(f"machine {host['host']} {host['cpu']} cpus {host['cpus']} kernel {host['kernel']}"
          f" governor {host['governor']} turbo {host['turbo']} load1 {host['load1_at_start']:.2f}")
    print(f"\n{'workload':20} round  {'p50':>8} {'p95':>8} {'p99':>8} {'worst':>8} ms  >8.33ms  misses  late ms  ticks/s  RSS MiB  other CPUs")
    for workload, measured in result["workloads"].items():
        for number, row in enumerate(measured["rounds"], 1):
            paced = workload.endswith("-paced")
            misses = str(row.get("deadline_misses", 0)) if paced else "-"
            late = f"{row.get('worst_lateness_ns', 0) / 1e6:.2f}" if paced else "-"
            times = " ".join(f"{row[name] / 1e6:8.3f}" for name in ("p50_ns", "p95_ns", "p99_ns", "worst_ns"))
            print(f"{workload:20} {number:5}  {times}     {row['ticks_over_budget']:7} {misses:>7} {late:>8}"
                  f" {row['ticks_per_second']:8.1f} {row['peak_rss_kib'] / 1024:8.1f} {row['other_cpus']:11.2f}")
    print("\nmean phase time in the last round, ms")
    for workload, measured in result["workloads"].items():
        phases = measured["rounds"][-1]["phase_mean_ns"]
        print(f"{workload:20} " + " ".join(f"{name[:-3]}={value / 1e6:.3f}" for name, value in phases.items()))
    for title, key in (("counted per tick, DRAM bytes for the whole machine", "counters"), ("CPU self time", "attribution")):
        found = result.get(key, {"unavailable": "a bundle has no source for hirsel prof to build"})
        if "unavailable" in found:
            print(f"\n{title}: UNAVAILABLE: {found['unavailable']}")
            continue
        print(f"\n{title}")
        for simulation, value in found.items():
            if key == "counters":
                for number, row in enumerate(value["rounds"], 1):
                    print(f"{simulation:20} {number:5}  " + " ".join(f"{name}={amount:,}" for name, amount in row.items()))
                continue
            print(f"{simulation}, {value['samples']} samples, profiler warnings: {', '.join(value['warnings']) or 'none'}")
            for function, share in value["self_time"].items():
                print(f"  {share:6.1%}  {function}")
    print()


def conclude(result, baseline, judge=compare_timing):
    """0 when everything asked for was judged and passed, 1 for a failure, and 2 when nothing failed
    but the timings are inconclusive."""
    failures, unjudged = list(result["simulation_failures"]), []
    if disturbed := interference(result):
        print(f"other work ran beside {len(disturbed)} rounds, the first: {disturbed[0]}")
    if not result["simulation_judged"]:
        print("digests recorded, not judged")
    elif not failures:
        print("simulation matches the reference on every tick")
    if baseline:
        try:
            lines, judged, unjudged = judge(baseline, result)
            print("\n".join(lines))
            failures += judged
        except Inconclusive as reason:
            unjudged = [str(reason)]
    else:
        print("no baseline run given: timing reported, not judged")
    for failure in failures:
        print(f"FAIL {failure}")
    for reason in unjudged:
        print(f"INCONCLUSIVE timing: {reason}")
    return 1 if failures else 2 if unjudged else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    check = commands.add_parser("check")
    bundle = commands.add_parser("bundle")
    bundle.add_argument("directory", type=Path)
    run = commands.add_parser("run")
    run.add_argument("--bundle", type=Path, required=True)
    compare = commands.add_parser("compare")
    run.add_argument("--beside", type=Path, help="another bundle to alternate with and compare timings with")
    compare.add_argument("baseline", type=Path)
    compare.add_argument("candidate", type=Path)
    for command in (check, bundle):
        command.add_argument("--hirsel", default=os.environ.get("HIRSEL", "hirsel"))
        command.add_argument("--package-store", default=".store")
    for command in (check, run):
        command.add_argument("--out", type=Path, required=True)
        command.add_argument("--against", type=Path, help="a finished run to compare timings with")
        command.add_argument("--rounds", type=int, help=f"default 3, or {PAIRS} with --beside")
        command.add_argument("--cpus", type=parse_cpus, default=os.sched_getaffinity(0))
        command.add_argument("--sudo-perf", action="store_true", help="count events through sudo -n perf")
        command.add_argument("--record", action="store_true", help="write digests without judging them")
    args = parser.parse_args()

    if args.command == "bundle":
        build_bundle(args.directory, args.hirsel, args.package_store)
        return 0
    if args.command == "compare":
        candidate = load_run(args.candidate)
        report(candidate)
        return conclude(candidate, load_run(args.baseline))
    prefix = ["sudo", "-n"] if args.sudo_perf else []
    baseline = load_run(args.against) if args.against else None
    if args.command == "run" and args.beside:
        if args.against:
            parser.error("--beside and --against both name a baseline")
        sides = [(args.bundle.resolve(), args.out), (args.beside.resolve(), args.out / "beside")]
        result, beside = run_bundles(sides, args.rounds or PAIRS, args.cpus, prefix, args.record)
        print("the build beside it")
        report(beside)
        report(result)
        return conclude(result, beside, compare_pairs)
    rounds = args.rounds or 3
    if args.command == "run":
        [result] = run_bundles([(args.bundle.resolve(), args.out)], rounds, args.cpus, prefix, args.record)
    else:
        built = args.out / "bundle"
        build_bundle(built, args.hirsel, args.package_store)
        [result] = run_bundles([(built.resolve(), args.out / "run")], rounds, args.cpus, prefix, args.record)
        result["attribution"] = attribution(args.hirsel, args.package_store, args.out)
        save(args.out / "run", result)
    report(result)
    return conclude(result, baseline)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Failure as failure:
        sys.exit(f"FAIL {failure}")
