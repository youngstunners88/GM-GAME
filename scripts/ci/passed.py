#!/usr/bin/env python3
"""Has the full check already passed on exactly this content?

Prints the run's id and exits 0, or exits 1. With --build it names a run whose finished web build can still be downloaded. The content is the commit's tree without web/game/, which CI regenerates.
The workflow file and every test are part of that tree, so an equal tree means the same checks. Any doubt means no.
"""
import importlib.util, json, os, subprocess, sys, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("ship_train", os.path.join(os.path.dirname(HERE), "ship-train.py"))
train = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(train)
BUILD = "godot-web-export"
LOOK_BACK = 40  # commits: a landed train is the tip itself or a parent of the merge that landed it


def get(path):
    url = f"https://api.github.com/repos/{train.repo()}/actions/{path}"
    request = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json"})
    if os.environ.get("GH_TOKEN"):
        request.add_header("Authorization", f"Bearer {os.environ['GH_TOKEN']}")
    with urllib.request.urlopen(request, timeout=30) as answer:
        return json.load(answer)


def runs_on(sha):
    return get(f"workflows/{train.WORKFLOW}/runs?head_sha={sha}&status=success")["workflow_runs"]


def has_build(run):
    return any(a["name"] == BUILD and not a["expired"] for a in get(f"runs/{run['id']}/artifacts?per_page=100")["artifacts"])


def find(head="HEAD", ask=runs_on, also=lambda run: True):
    want = train.tree_key(head)
    for sha in subprocess.run(["git", "rev-list", f"--max-count={LOOK_BACK}", head], capture_output=True, text=True, check=True).stdout.split():
        if train.tree_key(sha) != want:
            continue
        for run in ask(sha):
            home = (run.get("head_repository") or {}).get("full_name", "").lower() == train.repo().lower()
            if run["head_sha"] == sha and run["status"] == "completed" and run["conclusion"] == "success" and home and also(run):
                return run["id"]
    return None


if __name__ == "__main__":
    try:
        found = find(also=has_build) if "--build" in sys.argv else find()
    except Exception as e:
        print(f"could not ask for earlier runs, so the full check runs: {e}", file=sys.stderr)
        found = None
    if found:
        print(found)
    sys.exit(0 if found else 1)
