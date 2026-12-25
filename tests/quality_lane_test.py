#!/usr/bin/env python3
"""python3 tests/quality_lane_test.py"""
import copy
import importlib.util
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location("lane", os.path.join(ROOT, "scripts/quality-lane.py"))
lane = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lane)
T = lane.table()
L = T["lanes"]
PLAN = lane.PLANS + "a.json"


def check(name, *changes):
    return lane.breaches(L[name], list(changes), T["always_allowed"])


class Lanes(unittest.TestCase):
    def test_table_is_sound(self):
        self.assertEqual(lane.problems(T), [])

    def test_a_builder_that_can_judge_is_refused(self):
        t = copy.deepcopy(T)
        t["lanes"]["adjust"]["may_write"].append("ops/playtest/*")
        self.assertTrue(lane.problems(t))

    def test_adjust_cannot_touch_verdicts_or_goals(self):
        self.assertEqual(check("adjust", ("src/episode2/x.gd", None, None)), [])
        self.assertTrue(check("adjust", (lane.VERDICTS, None, None)))
        self.assertTrue(check("adjust", (PLAN, None, '{"goal": "a"}')))

    def test_playtest_cannot_fix_the_game_or_move_a_goal(self):
        self.assertTrue(check("playtest", ("src/x.gd", None, None)))
        self.assertEqual(check("playtest", (PLAN, '{"goal": "a", "steps": []}', '{"goal": "a", "steps": [1]}')), [])
        self.assertTrue(check("playtest", (PLAN, '{"goal": "a"}', '{"goal": "b"}')))
        self.assertTrue(check("playtest", (PLAN, '{"goal": "a"}', None)))

    def test_review_changes_nothing(self):
        self.assertTrue(check("review", ("STATUS.md", None, None)))

    def test_routes(self):
        for words, want in {"did you play it, is it live": "playtest", "review this branch before it ships": "review",
                            "the bears look wrong, fix them": "adjust", "are the goals met": "playtest", "make the saloon look better": "adjust",
                            "open a session for that": "dispatch",
                            "write the acceptance criteria": "goals"}.items():
            self.assertEqual(lane.route(words, L)[0], want, words)
        self.assertEqual(lane.route("hello", L), [])


if __name__ == "__main__":
    unittest.main()
