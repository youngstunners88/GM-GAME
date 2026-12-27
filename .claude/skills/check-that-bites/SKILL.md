---
name: check-that-bites
description: Make sure a check really stops the fault it is there for. Use when adding or changing a gate, test, hook, probe, CI step or routine; when something reached the founder or a player although "all checks passed"; when a check has not failed for weeks; and to carry out the findings of a harness-audit.
---
# A check that bites

A check that cannot fail is worse than none: everybody stops looking. `harness-audit` finds such checks; this skill repairs or writes them.

# 1. "Why did the checks miss it?"

Take the real fault (a crash report, his picture, the broken build) and answer in this order. Stop at the first no.
1. **Was there a check for it?** No: write one from the real fault, not from an idea of it.
2. **Did it run there?** Hooks run only in Claude sessions, some tools only on the laptop, a gate only when the workflow names it.
   Search the workflow for its name.
3. **Could it see the fault?** Without a browser, no gate sees full browser memory, shader stops or a missing second pack. Without a display,
   a test that waits for a drawn frame hangs.
4. **Did it look at the right thing?** Folders that do not exist, a pattern no real command matches, the source instead of the shipped file.
5. **Did it say so, and did anyone read it?** A warning with exit 0 from a hook is not shown to the agent. A report nobody opens is not a check.

# 2. Rules for a new or repaired check

- **It fails on the broken thing first.** Run it on the old code or the old build and keep that line for the commit message: "0 drawn, 58 lost".
  Old itch builds can often still be downloaded: the build number is in the crash report.
- **It passes on good work that looks similar.** Try three near misses. A check that cries wolf gets switched off.
- **Three answers, not two:** passed, failed, could not check. "Could not check" is never a pass; give it its own exit code or message.
- **It reads what ships:** the exported pack, the real page, the command as people write it.
- **It names the fault and the way out** in one line: the file, the number, the skill.
- **It ends.** A time limit on everything, and one repeat at most.
- **One owner.** Extend the check that is there. No second script beside the first.

# 3. Hooks (`.claude/hooks/`)

- `PreToolUse` runs before the command. In `git add -A && git commit` nothing is staged yet when the hook looks.
- Real commands are chains: `cd x && git push`, `git -C y commit`, a heredoc with the word "git push" in it. Read the parts, do not match the start.
- Only exit 2 blocks, and only then does the agent read the message.
- `Stop` fires after every answer: anything it appends must first check that something changed.
- A hook is a guard against slips. What must never happen needs a second barrier that does not depend on the command's text: CI, or branch
  protection on GitHub.
- Hooks decide what sessions may do. If an edit to one is refused, leave it, write the change down in the audit report and tell the founder.

# 4. Carrying out an audit report

1. Check each finding again on today's master: reproduce it with one command. A proposal is an idea until it was tried.
2. One finding, one change, one proof. Order: checks that are broken, checks that see nothing, missing ones, noise.
3. Update the finding's row: applied, refused, or wrong, with the proof. Correct the report where the proposal turned out too weak.
4. Audit again after a big change to the train, the hooks or the model, or when a fault passes every check.

# 5. Done

- The line that shows it failing on the broken version, and the line that shows it passing on the good one.
- It is named in the workflow, the routine or the settings that run it, and it was seen running there: read the log of that run.
- The routing row and the area page name it.
