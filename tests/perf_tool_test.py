"""perf.py must refuse a gain that is not real. Run: python3 tests/perf_tool_test.py"""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent / "scripts/perf.py"


class PerfTool(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = Path(self.tmp.name)
        self.job = self.dir / "job.sh"

    def run_tool(self, *args):
        return subprocess.run([sys.executable, TOOL, *args], capture_output=True, text=True,
                              env=dict(os.environ, PERF_DIR=str(self.dir / "perf")))

    def change(self, old, new, *extra):
        self.job.write_text(old)
        first = self.run_tool("before", "job", "-n", "3", *extra, "--", "bash", str(self.job))
        self.assertEqual(first.returncode, 0, first.stderr)
        self.job.write_text(new)
        return self.run_tool("after", "job")

    def report(self):
        return (self.dir / "perf/shipped-optimizations.md").read_text()

    def test_real_gain_is_logged(self):
        got = self.change("sleep 0.3; echo ok", "sleep 0.05; echo ok")
        self.assertIn("WIN", got.stdout)
        self.assertEqual(got.returncode, 0)
        self.assertIn("| job |", self.report())

    def test_changed_output_is_rejected(self):
        got = self.change("sleep 0.3; echo 10 checks", "echo 9 checks")
        self.assertIn("REJECTED", got.stdout)
        self.assertEqual(got.returncode, 1)
        self.assertNotIn("| job |", self.report())

    def test_changed_exit_code_is_rejected(self):
        self.assertIn("REJECTED", self.change("sleep 0.3; exit 1", "exit 0").stdout)

    def test_same_speed_is_no_gain(self):
        self.assertIn("NO GAIN", self.change("sleep 0.1; echo ok", "sleep 0.1; echo ok").stdout)

    def test_slower_is_no_gain(self):
        self.assertIn("NO GAIN", self.change("echo ok", "sleep 0.1; echo ok").stdout)

    def test_after_without_before_is_refused(self):
        got = self.run_tool("after", "job")
        self.assertNotEqual(got.returncode, 0)
        self.assertIn("No 'before' number", got.stderr)

    def test_another_machine_is_refused(self):
        self.change("sleep 0.1", "true")
        path = self.dir / "perf/benchmarks/job.json"
        path.write_text(json.dumps(dict(json.loads(path.read_text()), machine="other")))
        self.assertIn("one machine", self.run_tool("after", "job").stderr)

    def test_changing_output_needs_ignore(self):
        self.job.write_text("date +%N")
        got = self.run_tool("before", "job", "-n", "3", "--", "bash", str(self.job))
        self.assertIn("--ignore", got.stderr)
        got = self.change("echo took $RANDOM; echo ok; sleep 0.2", "echo took $RANDOM; echo ok", "--ignore", "^took")
        self.assertIn("WIN", got.stdout)

    def test_profile_names_the_slow_line(self):
        self.job.write_text("true\nsleep 0.3\ntrue\n")
        got = self.run_tool("profile", "job", "--", "bash", str(self.job))
        self.assertIn("job.sh:2 sleep 0.3", got.stdout.splitlines()[2], got.stdout + got.stderr)
        slow = self.dir / "slow.py"
        slow.write_text("import time\ndef wait():\n    time.sleep(0.3)\nwait()\n")
        got = self.run_tool("profile", "py", "--", "python3", str(slow))
        self.assertIn("sleep", got.stdout.splitlines()[2])

    def test_profile_reads_the_game_profiler(self):
        fake = self.dir / "godot-fake"
        fake.write_text("""#!/bin/bash
for i in 1 2 3 4; do
printf 'FRAME: total: 1.0 script: 0.5/50 %%\\n0:res://a.gd::1::A.slow\\n\\ttotal: 0.3/30 %% \\tself: 0.2/20 %% tcalls: 3\\n1:res://a.gd::9::A.quick\\n\\ttotal: 0.1/1 %% \\tself: 0.01/1 %% tcalls: 1\\n'
done
""")
        fake.chmod(0o755)
        got = self.run_tool("profile", "game", "--", str(fake), "--headless", "res://tests/x.tscn")
        self.assertIn("3 sampled frames", got.stdout, got.stderr)
        self.assertRegex(got.stdout, r"0\.60.*A\.slow \(called 9 times\)")
        fake.write_text("#!/bin/bash\n")
        self.assertIn("No profile came back", self.run_tool("profile", "game", "--", str(fake), "x").stderr)

    def test_profile_refuses_what_it_cannot_read(self):
        self.assertIn("probes", self.run_tool("profile", "job", "--", "ls").stderr)


if __name__ == "__main__":
    unittest.main()
