#!/usr/bin/env python3
"""python3 tests/founder_eye_test.py"""
import glob
import importlib.util
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "scripts"))
import founder_eye as eye  # noqa: E402

spec = importlib.util.spec_from_file_location("live_playtest", os.path.join(ROOT, "scripts/live-playtest.py"))
live = importlib.util.module_from_spec(spec)
spec.loader.exec_module(live)

SEEN = "sharps_1_hip: fingers closed round the wrist of the stock"
ASK = {"grip": {"wrapped": "Closed?", "size": "Same size?"}}


def bad(verdicts, must=()):
    return eye.refusals(verdicts, must, lambda p: ASK.get(p, {}))


class Eye(unittest.TestCase):
    def test_every_look_points_at_real_things(self):
        self.assertTrue(eye.looks())
        for name, look in eye.looks().items():
            for path in look["pictures"] + [look["source"], f".claude/skills/{look['skill']}/SKILL.md"]:
                self.assertTrue(os.path.exists(os.path.join(ROOT, path)), path)
            for plan in look["plans"]:
                self.assertEqual(eye.plan_look(plan), name, plan)
            for w in look["watch"]:
                self.assertTrue(glob.glob(os.path.join(ROOT, w)), w)

    def test_plans_name_known_looks(self):
        for path in glob.glob(os.path.join(ROOT, eye.PLANS, "*.json")):
            with open(path) as f:
                look = json.load(f).get("standard")
            self.assertTrue(look is None or look in eye.looks(), path)

    def test_a_pass_needs_every_answer(self):
        self.assertTrue(bad({"grip": ["pass", "All four guns whole."]}))
        self.assertTrue(bad({"grip": ["pass", "", {"wrapped": ["yes", SEEN]}]}))
        self.assertEqual(bad({"grip": ["pass", "", {"wrapped": ["yes", SEEN], "size": ["yes", SEEN]}]}), [])

    def test_a_no_or_a_bare_yes_is_not_a_pass(self):
        self.assertTrue(bad({"grip": ["pass", "", {"wrapped": ["yes", SEEN], "size": ["no", SEEN]}]}))
        self.assertTrue(bad({"grip": ["pass", "", {"wrapped": ["yes", SEEN], "size": ["yes", "ok"]}]}))

    def test_fail_and_plain_plans_need_no_answers(self):
        self.assertEqual(bad({"grip": ["fail", "small gloves"], "cow": ["pass", "she turns"]}), [])

    def test_a_touched_look_cannot_be_skipped(self):
        self.assertTrue(bad({"cow": ["pass", "she turns"]}, ["grip"]))
        self.assertEqual(list(eye.touched(["src/episode2/chamber/ep2_armory_gun_view.gd", "README.md"])), ["lil-blunt-hands"])
        self.assertEqual(eye.touched(["STATUS.md"]), {})

    def test_a_board_holds_one_moment_of_every_weapon(self):
        self.assertEqual(eye.moments(["a_1_hip.jpg", "a_2_aim.jpg", "b_1_hip.jpg", "b_2_aim.jpg"]), [["a_1_hip.jpg", "b_1_hip.jpg"], ["a_2_aim.jpg", "b_2_aim.jpg"]])
        self.assertEqual(eye.moments(["draw_0.jpg", "draw_1.jpg"]), [["draw_0.jpg", "draw_1.jpg"]])

    def test_when_a_pass_is_due(self):
        due = live.verdict
        self.assertTrue(due(["a"], ["x"], {}, [], 2).startswith("WAIT"))
        self.assertTrue(due([], ["x", "y", "z"], {}, [], 99).startswith("NOTHING"))
        for args in ((["a"], ["x", "y", "z"], {}, [], 1), (["a"], ["x"], {"look": ["f"]}, [], 1), (["a"], ["x"], {}, ["held_grip"], 1), (["a"], ["x"], {}, [], 12)):
            self.assertTrue(due(*args).startswith("PLAY NOW"), args)

    def test_a_brief_has_five_parts_and_the_founders_words(self):
        fail = {"master": "c489fef0aa", "verdicts": {"held_grip": ["fail", "small hands on the Sharps", {"size": ["no", "half the size of the Borchardt's"]}]}}
        text = live.brief_text("held_grip", [fail])
        for part in ("IDENTITY", "TASK", "CONTEXT", "CONSTRAINTS", "OUTPUT", "half the size", "The founder said", "founder-eye", "claude/fix-held-grip-c489"):
            self.assertIn(part, text)
        with self.assertRaises(SystemExit):
            live.brief_text("held_grip", [fail, {"master": "x", "verdicts": {"held_grip": ["pass", "ok"]}}])

    def test_what_the_founder_said_becomes_a_question(self):
        said = [{"plan": "held_grip", "look": "lil-blunt-hands", "said": "no", "ask": "Is it his hand?"}]
        self.assertIn("Is it his hand?", eye.questions("held_grip", "lil-blunt-hands", said=said).values())
        self.assertNotIn("Is it his hand?", eye.questions("held_bow", "lil-blunt-bow", said=said).values())


class Turn(unittest.TestCase):
    REC = {"playtest": {"sha": "a", "holder": "acct-1", "session": "s1", "at": 1000}}

    def test_one_build_has_one_player(self):
        self.assertEqual(live.taken(self.REC, "a", "s2", 2000), "acct-1")
        self.assertIsNone(live.taken(self.REC, "a", "s1", 2000))
        self.assertIsNone(live.taken(self.REC, "b", "s2", 2000))
        self.assertIsNone(live.taken({}, "a", "s2", 2000))

    def test_a_dead_session_loses_its_turn(self):
        self.assertIsNone(live.taken(self.REC, "a", "s2", 1000 + live.TURN_HOURS * 3600))

    def test_the_latest_pass_counts_from_either_account(self):
        old, new = [{"played": "2026-12-23 10:00 UTC"}], [{"played": "2026-12-24 00:40 UTC"}]
        self.assertEqual(live.newest(old, new), new)
        self.assertEqual(live.newest(new, old), new)
        self.assertEqual(live.newest([], old), old)


if __name__ == "__main__":
    unittest.main()
