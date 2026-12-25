# IMPOSSIBLE.md

Empirical log of ambitious tasks that were tried and did not pass under real verification. Re-run entries as checks, limits and tools improve.
Skill: `be-superintelligent` (log and rerun modes).

---

## [2026-12-25] GitHub's own merge queue instead of our train

- **Status:** `OPEN`
- **Diagnosis:** outside limit
- **Goal:** Let GitHub batch, test and land ready branches, and delete `scripts/ship-train.py`.
- **Failing check:** GitHub offers merge queues only for repositories owned by an organization. This one belongs to a personal account.
- **Next time, try:** only if the repository ever moves to an organization. The train also handles holds, STATUS.md merges and two accounts, which the queue does not.

## [2026-12-25] Send the train's finished build to itch without building again on master

- **Status:** `OPEN`
- **Diagnosis:** missing permission
- **Goal:** Skip `prepare` and `export` on master (about 4 minutes) when the train already built the same content.
- **Failing check:** Reading another run's artifact needs the workflow token to have `actions: read`. The work order excluded wider permissions.
- **Next time, try:** with the founder's yes, `permissions: actions: read` for the `ship` job and `run-id` on its download step. The build tag must then name the train's commit.

## [2026-12-25] Restoring Godot's import by content alone

- **Status:** `SOLVED`
- **Diagnosis:** `missing-check`
- **Goal:** Restore the finished import and have Godot redo only changed files.
- **Failing check:** Godot 4.3 imported all 3,800 files again although every checksum matched.
- **Solved on:** 2026-12-25. Its source (`editor_file_system.cpp`) compares file times before checksums. `import_cache.py` puts the old times back on files
  whose git content is identical. A second trap: a model and the pictures unpacked from it must be redone together; `clean-import` found that.
