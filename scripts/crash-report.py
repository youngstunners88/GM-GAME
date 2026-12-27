#!/usr/bin/env python3
"""What really stopped the game for players: the browser crashes and memory warnings in Sentry, grouped by build. Read only.

  crash-report.py [--hours 24] [--build <text>]     exit 0 no crash, 1 crashes, 2 could not read
Needs SENTRY_TOKEN in the environment. It prints no key, no player id and no page address.
"""
import argparse, collections, datetime, json, os, sys, urllib.request

API = "https://sentry.io/api/0/organizations/gm-game/"
KINDS = (("cannot enlarge memory", "memory full"), ("engine_memory_high", "memory over 1500 MB (warning)"), ("no loader found", "a file was missing from the pack"),
         ("out of memory", "memory full"), ("stack overflow", "stack overflow"))
FATAL = ("RuntimeError", "engine_memory_high")


def get(path):
    request = urllib.request.Request(API + path, headers={"Authorization": "Bearer " + os.environ["SENTRY_TOKEN"], "User-Agent": "crash-report"})
    return json.load(urllib.request.urlopen(request, timeout=30))


def read(event):
    """(kind, time of the first note, seconds played after it, the last errors) of one event."""
    notes = [b for e in event.get("entries", []) if e["type"] == "breadcrumbs" for b in e["data"].get("values", [])]
    texts = [str(b.get("message") or "") for b in notes] + [event.get("title", "")]
    kind = next((name for words, name in KINDS if any(words in t.lower() for t in texts)), "engine stopped, cause not named")
    stamp = lambda b: datetime.datetime.fromisoformat(b["timestamp"].replace("Z", "+00:00"))
    first = stamp(notes[0]) if notes else None
    ends = [stamp(b) for b in notes if b.get("category") != "sentry.event"]
    span = (ends[-1] - first).total_seconds() if ends else 0
    last = [str(b.get("message"))[:150] for b in notes if b.get("level") == "error" and b.get("category") == "console" and "material" not in str(b.get("message"))][:2]
    return kind, first, span, last


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--hours", type=int, default=24)
    ap.add_argument("--build", default="")
    args = ap.parse_args()
    if not os.environ.get("SENTRY_TOKEN"):
        print("CRASH_REPORT: SENTRY_TOKEN is not set, nothing was read"); return 2
    since = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=args.hours)
    stops = {}
    try:
        issues = get(f"issues/?project=4511827931103232&query=&statsPeriod={max(1, -(-args.hours // 24))}d&limit=100")
        for issue in issues:
            if not issue["title"].startswith(FATAL):
                continue
            for event in get(f"issues/{issue['id']}/events/?full=true"):
                tags = {t["key"]: t["value"] for t in event.get("tags", [])}
                when = datetime.datetime.fromisoformat(event["dateCreated"].replace("Z", "+00:00"))
                if when < since or tags.get("environment") == "local" or args.build not in tags.get("dist", ""):
                    continue
                # one dead page sends several errors; a page opened after the other one stopped is a new stop
                found = read(event)
                same = lambda k: k[0] == tags.get("dist") and (found[1] or when) <= k[1] + datetime.timedelta(seconds=2) and (stops[k][1] or k[1]) <= when
                key = next((k for k in stops if same(k)), (tags.get("dist"), when))
                if key not in stops or stops[key][0].startswith("engine stopped"):
                    stops[key] = found
    except (OSError, ValueError, KeyError) as error:
        print(f"CRASH_REPORT: could not read Sentry ({type(error).__name__}); this is not a clean result"); return 2
    kst = datetime.timezone(datetime.timedelta(hours=9))
    for (build, when), (kind, _, span, last) in sorted(stops.items(), key=lambda s: s[0][1]):
        print(f"{when.astimezone(kst):%Y-%m-%d %H:%M} KST  build {build}  {kind}  after at least {span / 60:.0f} min")
        for line in last:
            print("    " + line)
    counts = collections.Counter(kind for kind, *_ in stops.values())
    print(f"CRASH_REPORT: {len(stops)} stops in {args.hours} h" + "".join(f", {n}x {k}" for k, n in counts.items()))
    return 1 if stops else 0


if __name__ == "__main__":
    sys.exit(main())
