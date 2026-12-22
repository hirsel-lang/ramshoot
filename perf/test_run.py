"""The comparison's own failure cases: each one, missed, would let a bad build pass."""
import copy
import unittest

import run


def digests(ticks):
    return {tick: {"rules": tick, "terrain": 7} for tick in range(1, ticks + 1)}


def timed(p50, p99, other_cpus=0.0, cycles=1e6, clock_mhz=5000, **machine):
    where = {"host": "box", "cpu": "c", "cpus": "0", "kernel": "k", "governor": "g", "turbo": "on"}
    rounds = [{"p50_ns": p50, "p99_ns": p99, "other_cpus": other_cpus}]
    counters = [{"cycles": cycles, "clock_mhz": clock_mhz, "other_cpus": 0.0}]
    return {
        "machine": {**where, **machine},
        "counters": {"server": {"rounds": counters}},
        "workloads": {"server-paced": {"simulation": "server", "rounds": rounds}},
    }


def in_turn(p99s):
    """A run with one round for each p99, on a machine doing much other work."""
    result = timed(100, 0)
    result["counters"]["server"]["rounds"] *= len(p99s)
    result["workloads"]["server-paced"]["rounds"] = [
        {"p50_ns": 100, "p99_ns": p99, "other_cpus": 9.0} for p99 in p99s
    ]
    return result


class Compare(unittest.TestCase):
    def test_names_the_first_tick_and_section_that_differ(self):
        wrong = copy.deepcopy(digests(9))
        wrong[8]["rules"] = wrong[4]["terrain"] = 0
        with self.assertRaisesRegex(run.Failure, r"tick 4 in terrain$"):
            run.compare_digests("s", digests(9), wrong)

    def test_a_run_that_stops_early_is_not_a_match(self):
        with self.assertRaisesRegex(run.Failure, "no tick 9"):
            run.compare_digests("s", digests(9), digests(8))
        with self.assertRaisesRegex(run.Failure, "incomplete run"):
            run.parse_output("columns tick wall_ns\ntick 1 5\ndone ticks=2\n", 2)

    def test_one_slow_second_reaches_the_run_percentile(self):
        # 19 seconds of 1 ms ticks and one of 100 ms: the mean of per-second p99s is 5.95 ms.
        self.assertEqual(run.percentile([1] * 2280 + [100] * 120, 99), 100)
        self.assertEqual(run.percentile([1] * 2280 + [100] * 120, 95), 1)

    def test_a_slower_tail_fails_when_the_median_does_not(self):
        _, slower, _ = run.compare_timing(timed(100, 200), timed(100, 300))
        self.assertEqual(len(slower), 1)
        self.assertIn("p99", slower[0])

    def test_a_slower_clock_is_neither_a_regression_nor_a_pass(self):
        _, failures, unjudged = run.compare_timing(timed(100, 200), timed(120, 240, clock_mhz=4200))
        self.assertEqual(failures, [])
        self.assertEqual(len(unjudged), 1)
        self.assertIn("server ran at 4200 MHz", unjudged[0])
        more_work = run.compare_timing(timed(100, 200), timed(120, 240, clock_mhz=4200, cycles=1.1e6))[1]
        self.assertTrue(any("server cycles" in failure for failure in more_work))

    def test_refuses_timings_from_another_placement_or_a_shared_machine(self):
        for other in ({"cpus": "16"}, {"other_cpus": 9.0}):
            with self.assertRaises(run.Inconclusive):
                run.compare_timing(timed(100, 200), timed(100, 200, **other))

    def test_builds_run_in_turn_are_judged_pair_by_pair(self):
        # The machine slows five-fold during the run, and both builds with it.
        drifting = [200, 400, 600, 800, 1000]
        slower = [value * 1.2 for value in drifting]
        _, failures, unjudged = run.compare_pairs(in_turn(drifting), in_turn(drifting))
        self.assertEqual((failures, unjudged), ([], []))
        _, failures, unjudged = run.compare_pairs(in_turn(drifting), in_turn(slower))
        self.assertEqual((len(failures), unjudged), (1, []))
        self.assertIn("p99", failures[0])
        # One pair that disagrees, or too few pairs, decides nothing either way.
        for before, after in ((drifting, [*slower[:4], 1000]), (drifting[:4], slower[:4])):
            _, failures, unjudged = run.compare_pairs(in_turn(before), in_turn(after))
            self.assertEqual(failures, [])
            self.assertTrue(any("p99" in reason for reason in unjudged))

    def test_a_disturbed_round_is_repeated_and_never_passed_off_as_clean(self):
        attempts = iter([("disturbed", 5.0, 10.0), ("clean", 0.1, 10.0)])
        spare = iter(range(1))
        self.assertEqual(run.undisturbed("round", lambda: next(attempts), spare), ("clean", 0.01))
        _, busy = run.undisturbed("round", lambda: ("disturbed", 5.0, 10.0), spare)
        self.assertGreater(busy, run.OTHER_CPUS_LIMIT)


if __name__ == "__main__":
    unittest.main()
