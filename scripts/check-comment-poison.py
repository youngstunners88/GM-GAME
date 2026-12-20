#!/usr/bin/env python3
"""Flag narrative / history / justification comments in GDScript.

Rules (see .claude/skills/no-comment-poisoning/SKILL.md):
  * a run of more than MAX_BLOCK consecutive comment lines is a story, not a note
  * a comment naming a date, a model, a founder residual, a PR, a session,
    or describing what a previous version did is poison, whatever its length

Usage:
  check-comment-poison.py [PATH ...]          scan files/dirs (default: ENFORCED)
  check-comment-poison.py --diff [BASE]        scan only comment lines ADDED since
                                               BASE (default origin/master), all of src/
  check-comment-poison.py --list               print every hit, exit 0
Exit status 1 on any violation.
"""
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))

# Paths held fully clean.
ENFORCED = ['src']

MAX_BLOCK = 3

POISON = [
    (r'\b20\d\d-\d\d(-\d\d)?\b', 'date'),
    (r'\b(kimi|deepseek|grok|fable|opus|sonnet|haiku|claude|gpt-?\d|astra|qwen|gemini|codex|jev|muse spark)\b', 'model name'),
    (r'\bfounder\b|\bowner rage\b|\bresidual\b', 'founder residual'),
    (r'PROMPT_[A-Z0-9_]+', 'founder residual'),
    (r'\bPR\s*#?\d+|\bpull request\b|\btask #\d+|\bissue #\d+', 'PR / ticket number'),
    (r'\bsession\b(?!_)', 'session reference'),
    (r'(?<=\w )used to\b|\bpreviously\b|\bwas reverted\b|\breverted\b|\bno longer\b|\bthe old\b|\bold (code|version|path|fix)\b', 'history'),
    (r'\broot cause\b|\bregress(ed|ion)?\b|\bhotfix\b', 'bug history'),
    (r'\bdo not (raise|lower|change|touch) this\b|\bwithout running\b', 'tribal warning'),
    (r'\bsee [\w./-]+\.md\b|\bLAYER_SHIFT\b', 'doc pointer'),
]
POISON_RE = [(re.compile(p, 0 if 'PROMPT_' in p else re.IGNORECASE), why) for p, why in POISON]


def comment_columns(lines):
    """Per line: (column where a comment starts or None, line starts inside a string)."""
    out = []
    quote = None  # '"', "'", '"""' or "'''"
    for line in lines:
        starts_in_string = quote is not None
        col = None
        i = 0
        if quote in ('"', "'"):
            quote = None  # single-quoted strings do not span lines
        while i < len(line):
            if quote:
                if line[i] == '\\':
                    i += 2
                    continue
                if line.startswith(quote, i):
                    i += len(quote)
                    quote = None
                    continue
                i += 1
                continue
            if line.startswith('"""', i) or line.startswith("'''", i):
                quote = line[i:i + 3]
                i += 3
                continue
            c = line[i]
            if c in '"\'':
                quote = c
            elif c == '#':
                col = i
                break
            i += 1
        out.append((col, starts_in_string))
    return out


def comment_part(line):
    """Comment text of a single line (no multi-line string context), or None."""
    col = comment_columns([line])[0][0]
    return None if col is None else line[col:]


def poison_reasons(text):
    return [why for rx, why in POISON_RE if rx.search(text)]


def scan_text(path, lines, only_lines=None):
    """Yield (line_no, reason, text). only_lines restricts hits to those numbers."""
    hits = []
    block = []  # (line_no, text) of consecutive full-line comments

    def flush():
        if len(block) > MAX_BLOCK:
            first = block[0][0]
            if only_lines is None or any(n in only_lines for n, _ in block):
                hits.append((first, '%d-line comment block' % len(block), block[0][1].strip()))
        block.clear()

    cols = comment_columns(lines)
    for n, line in enumerate(lines, 1):
        col, in_string = cols[n - 1]
        stripped = line.strip()
        full = col is not None and not in_string and not line[:col].strip()
        c = None if col is None else line[col:].strip()
        if full:
            block.append((n, stripped))
        else:
            flush()
        if c is None or c.startswith('#region') or c.startswith('#endregion'):
            continue
        if only_lines is not None and n not in only_lines:
            continue
        for why in poison_reasons(c):
            hits.append((n, why, c.strip()))
    flush()
    return [(path, n, why, txt) for n, why, txt in hits]


def locked_files():
    # Founder-locked title-screen files change only with the founder's say-so (scripts/front-page-lock.sh).
    out = subprocess.run(['bash', 'scripts/front-page-lock.sh', 'list'], cwd=ROOT,
                         capture_output=True, text=True).stdout
    return set(out.split())


def gd_files(paths):
    skip = locked_files()
    for p in paths:
        if p in skip:
            continue
        ap = os.path.join(ROOT, p)
        if os.path.isfile(ap):
            yield p
        for dp, _, fs in os.walk(ap):
            for f in sorted(fs):
                rel = os.path.relpath(os.path.join(dp, f), ROOT)
                if f.endswith('.gd') and rel not in skip:
                    yield rel


def added_lines(base):
    out = subprocess.run(['git', 'diff', '-U0', base, '--', 'src/*.gd', 'src/**/*.gd'],
                         cwd=ROOT, capture_output=True, text=True).stdout
    added, cur = {}, None
    for line in out.splitlines():
        if line.startswith('+++ '):
            cur = line[6:] if line.startswith('+++ b/') else None
        elif line.startswith('@@') and cur:
            m = re.search(r'\+(\d+)(?:,(\d+))?', line)
            start, count = int(m.group(1)), int(m.group(2) or 1)
            added.setdefault(cur, set()).update(range(start, start + count))
    return added


def main(argv):
    list_only = '--list' in argv
    argv = [a for a in argv if a != '--list']
    hits = []
    if argv and argv[0] == '--diff':
        base = argv[1] if len(argv) > 1 else 'origin/master'
        skip = locked_files()
        for path, nums in added_lines(base).items():
            if path in skip:
                continue
            ap = os.path.join(ROOT, path)
            if os.path.exists(ap):
                with open(ap, encoding='utf-8', errors='replace') as f:
                    hits += scan_text(path, f.read().splitlines(), nums)
    else:
        for path in gd_files(argv or ENFORCED):
            with open(os.path.join(ROOT, path), encoding='utf-8', errors='replace') as f:
                hits += scan_text(path, f.read().splitlines())
    for path, n, why, txt in hits:
        print('%s:%d: [%s] %s' % (path, n, why, txt[:110]))
    if list_only:
        return 0
    if hits:
        print('\n%d comment-poison hit(s). Delete the story; keep at most a short note on '
              'current intent. Skill: .claude/skills/no-comment-poisoning/SKILL.md' % len(hits))
        return 1
    print('comment-poison: clean')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
