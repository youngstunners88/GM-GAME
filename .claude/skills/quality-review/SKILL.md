---
name: quality-review
description: Judge one finished GM-GAME branch before it boards the merge train - does it do what was asked, does it break a neighbour, is there proof. Read-only; the builder makes the fixes. Use for "review this branch", "is this ready to ship", "second pair of eyes". For the live build after a train use train-playtest.
---
# Quality review

Read only. Findings go to the builder; nothing is edited here.

1. `git fetch origin`, then `git diff origin/master...<branch> --stat`. Read the request and the plans the branch carries.
2. Four questions, in this order:
   - **Asked:** is every part of the request there? Is there anything nobody asked for?
   - **Works:** follow the new code from the player's input to the result. Name an input that breaks it. Check save and reload, dying, and
     coming back to the place.
   - **Neighbours:** search for every other user of what changed. Does another branch marked ready touch the same file (`ship.py queue`)?
   - **Proof:** is there a test that fails without the change, and a picture for anything visible? A claim without either is a finding.
     `python3 scripts/founder_eye.py touched` names the founder's fixed looks at risk; no board beside his picture is a finding.
3. Confirm each finding in the code or by running it. Drop what you cannot confirm, or label it a question.
4. Report, worst first: `file:line`, what happens to the player, how to see it. Mark each **must fix** or **could be better**.
5. End with one line: ready, or not ready because of which finding.

Judge the work, not its style. Code structure alone goes to `code-review`, security to `game-security-sentinel`. A review does not hold up a
ship: the gates and the builder decide that.

## Tools for looking, instead of trusting the claim
- **A face or a mouth:** `python3 tools/ep2_lips/face_view.py out.png a.glb` (seconds, no engine); every speaker in the engine, or a film with
  sound: `tools/ep2_shots/mouths_shot.tscn`. Ask: do the lips shut on silence, is it the right person, is anything showing through?
- **A new line, speaker or speaker GLB:** `python3 tools/ep2_lips/tracks.py --check` and `EP2_MOUTHS`. A re-exported model silently loses its lips.
- **Motion:** one contact sheet shows a whole clip: `ffmpeg -i film.avi -vf "fps=2,scale=200:-1,tile=10x10" -frames:v 1 sheet.png`. For a match to a
  reference, put both sheets at the same frame rate side by side and compare frame by frame; do not judge from two stills.
- **A model changed:** search the tests and the game for anything that counts its bones, surfaces or triangles.
- **Which outside tool fits a job, and which are only parked:** `gm-game-3d-tools-setup`, "Tool router".
