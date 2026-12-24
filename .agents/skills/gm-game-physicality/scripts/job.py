"""Create missing physicality notes while preserving previous work."""
import argparse
from pathlib import Path
import re

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("action")
parser.add_argument("--episode", choices=["ep1", "ep2"], default="ep2")
args = parser.parse_args()
if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", args.action):
    parser.error("Use lowercase words separated by hyphens.")
skill = Path(__file__).resolve().parents[1]
job = skill.parents[2] / "design" / args.episode / "motion/jobs" / args.action
job.mkdir(parents=True, exist_ok=True)
fields = {
    "01-reference": ["Source and replay", "Timed beats", "Targets and constraints"],
    "02-blockout": ["Clock and support intervals", "Marker paths", "Comparison"],
    "03-transfer": ["Mapping and motion owner", "Contacts and interruptions", "Patch and rollback"],
    "04-playtest": ["Build and commands", "Before vs after with units", "Evidence and verdict"],
}
for stage, headings in fields.items():
    note = job / (stage + ".md")
    try:
        with note.open("x", encoding="utf-8") as out:
            out.write(f"# {args.action} / {stage}\n\nStatus — unverified\n")
            for heading in headings:
                out.write(f"\n## {heading}\n\n")
    except FileExistsError:
        if not note.is_file():
            raise
print(job)
