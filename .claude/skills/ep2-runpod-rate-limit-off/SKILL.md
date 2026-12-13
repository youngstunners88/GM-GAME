---
name: ep2-runpod-rate-limit-off
description: Switch the GM-GAME gate pod off before the Claude usage limit cuts the session, and back on after - read the plan limits with get_usage, stop the pod at the threshold, let the pod's own idle guard catch the case where the session is cut first, and restart (or replace) it when work resumes. TRIGGER on "switch off the runpod before rate limits", "stop the pod", "I hit my usage limit", "usage limit has reset", "ignite / fire up the runpod again", at the start of every long gate or capture batch while a pod is up, and before any wait longer than 20 minutes.
---

# The pod goes off before the limit does

A pod bills by the hour whether or not this session is alive. On 2026-12-12 the session hit the 5-hour limit mid-job; the pod (RTX 4090,
$0.34/h) was only saved by its idle guard, and could not be started again afterwards (a stopped pod restarts only on its own host, and that
host's GPU had been taken). Two layers, because once the limit hits Claude cannot run a single command:

1. **Claude stops it first** (this skill), from the usage numbers.
2. **The pod stops itself** (`tools/ep2_runpod/idle_guard.sh`, `IDLE_MIN` 20): no `gate_pod.sh` call and no Godot for 20 minutes -> stop.
   This is the switch that works when the session is already cut off. Stop keeps `/workspace` (the clone and the 1.3 GB import).

## Check (cheap, do it often)
Call `mcp__ccd_session_mgmt__get_usage` (deferred: load it with ToolSearch `select:mcp__ccd_session_mgmt__get_usage`). Read
`plan.windows[]`: the "5-hour limit" and "Weekly · all models" `percentUsed`, and `resetsIn`.

When: before starting a gate battery or a capture batch on the pod, after any long background wait, and whenever the session has been
working for an hour since the last check. It is one read-only call.

## Stop at the threshold
- **5-hour window >= 85%, or weekly >= 95%:** let a gate that is already running finish only if it ends within ~5 minutes; then
  `mcp__runpod-key__pod-action` `{"action": "stop"}` on the pod id from project memory (`runpod-pod-gm-fts3-round2` or its successor),
  read `get-pod` back (status `EXITED`), and update the memory note ("stopped at N% for the usage limit, resets in X").
- **Before any wait over 20 minutes with no pod work** (a CI run, a long laptop capture): stop it too; the guard would anyway.
- Tell the user in one line: pod stopped, what it saved per hour, how to bring it back.
- Never `terminate` for a usage limit: that throws the clone and the import away. Terminate only when the job is done.

## Back on after the reset
1. `pod-action` `{"action": "start"}`. If it answers "not enough free GPUs on the host machine", the host was taken: create a new pod
   instead (`ep2-runpod-gate-pod`: cheapest class with stock, >= 8 vCPU, the same image, ports, `PUBLIC_KEY` and 50 GB `/workspace`),
   then delete the stopped one (it still bills its disk) and update memory.
2. The SSH port changes on every start. Read it from inside the pod (the v2 API's `ssh.direct` is often null):
   `exec-pod` -> `sh -c "cat /proc/1/environ | tr '\0' '\n' | grep -E '^RUNPOD_(PUBLIC_IP|TCP_PORT_22)='"`, then
   `tools/ep2_runpod/pod_ssh_refresh.sh <ip> <port>` (rewrites the `gm-pod` Host entry, keeps a backup, tests the login).
3. A started pod still has `/workspace`: just restart the guard (`gate_pod.sh run true` touches it; `setup` again only on a new pod).

## Stopping has a price on community cloud
A stopped community pod restarts only on its own host, and twice in two days (2026-12-12, 12-13) that host's GPU had been taken: the
pod had to be replaced and set up again (~15 min). So stop for the usage limit and for long idle waits, but for a wait under ~30 min
while more pod work follows, keeping it running ($0.13-0.34/h) is usually cheaper than a rebuild.

## Lessons from the first run (2026-12-12)
- `gate_pod.sh sync` sends only files that differ from the pod's base commit: a file put BACK to that commit is not re-sent. For a
  mutation check, copy the mutated file over by hand (`git show HEAD:f | ssh gm-pod "cat > /workspace/repo/f"`) and restore it after.
- Some hosts' Xvfb crashes on the mounted NVIDIA GLX library: captures run on the laptop then; the pod does headless gates.
- CI runs every gate on one shared save: start a session-path gate from a clean armory (`armory.restore(Ep2ArmoryState.new().snapshot())`)
  or it inherits another gate's dead ridge men. The pod gives each gate a fresh save, so it hides this: CI is still the gate.
- While a long CI block runs in `/workspace/repo`, do other work in a copy (`cp -a repo repo2`) so syncing does not change files under it.
