"""Repository hygiene checks: Markdown links and anchors, size budgets and layout rules.

Run from anywhere with `python3 .github/scripts/check_docs.py` (or `make docs`).
Exits nonzero and lists every problem found. Standard library only.
"""
import os
import re
import subprocess
import sys
import unicodedata

ROOT = subprocess.run(
    ["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True
).stdout.strip()
os.chdir(ROOT)

BUDGETS = {"notes/analysis-plan.md": 15_000, "AGENTS.md": 8_000}
LINK = re.compile(r"\]\(<?([^)\s>]+)>?(?:\s+(?:\"[^\"]*\"|'[^']*'))?\)")
FENCE = re.compile(r"^(```|~~~)")
CODE_BLOCK = re.compile(r"^(```|~~~).*?^\1[^\n]*$", re.S | re.M)
CODE_SPAN = re.compile(r"`[^`\n]*`")


def tracked():
    out = subprocess.run(["git", "ls-files", "-z"], capture_output=True, text=True, check=True).stdout
    return [path for path in out.split("\0") if path and os.path.exists(path)]


def tracked_paths(files):
    """Tracked files and their directories, compared case-sensitively as on Linux CI."""
    paths = set(files)
    for path in files:
        parent = os.path.dirname(path)
        while parent:
            paths.add(parent)
            parent = os.path.dirname(parent)
    return paths


def slug(text):
    """GitHub's heading anchor: lower case, drop punctuation, spaces become hyphens."""
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"<[^>]+>", "", text)
    text = text.replace("`", "").strip().lower()
    return "".join(
        "-" if ch == " " else ch
        for ch in text
        if ch in " -_" or unicodedata.category(ch)[0] in "LN"
    )


_anchors = {}


def anchors(path):
    if path not in _anchors:
        found, counts, fenced = set(), {}, False
        with open(path, encoding="utf-8") as handle:
            for line in handle:
                if FENCE.match(line.lstrip()):
                    fenced = not fenced
                if fenced:
                    continue
                heading = re.match(r"^(#{1,6})\s+(.*?)\s*#*\s*$", line)
                if heading:
                    base = slug(heading.group(2))
                    n = counts.get(base, 0)
                    found.add(base if n == 0 else f"{base}-{n}")
                    counts[base] = n + 1
                found.update(re.findall(r'<a (?:name|id)="([^"]+)"', line))
        _anchors[path] = found
    return _anchors[path]


def check_links(files, problems):
    known = tracked_paths(files)
    for path in (f for f in files if f.endswith(".md")):
        base = os.path.dirname(path)
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        text = CODE_SPAN.sub("", CODE_BLOCK.sub("", text))
        for target in LINK.findall(text):
            if re.match(r"^[a-z][a-z0-9+.-]*:", target):
                continue
            file_part, _, anchor = target.partition("#")
            resolved = os.path.normpath(os.path.join(base, file_part)) if file_part else path
            if resolved not in known and resolved != ".":
                problems.append(f"{path}: broken link {target}")
            elif anchor and resolved.endswith(".md") and not re.match(r"^L\d+", anchor):
                if anchor not in anchors(resolved):
                    problems.append(f"{path}: missing anchor {target}")


def check_budgets(problems):
    for path, limit in BUDGETS.items():
        size = os.path.getsize(path)
        if size > limit:
            problems.append(f"{path}: {size} bytes, over the {limit}-byte budget; move detail to linked documents")
    with open("CLAUDE.md", encoding="utf-8") as handle:
        if handle.read().strip() != "@AGENTS.md":
            problems.append("CLAUDE.md: must be the single line @AGENTS.md")


def check_layout(files, problems):
    for path in files:
        if path.startswith("Reports/"):
            problems.append(f"{path}: reports live in reports/ (lower case)")
        if path.startswith("scripts/") and path.endswith(".py"):
            problems.append(f"{path}: Python belongs in python/; scripts/ holds Julia entry points")


def main():
    files = tracked()
    problems = []
    check_links(files, problems)
    check_budgets(problems)
    check_layout(files, problems)
    for problem in problems:
        print(problem)
    if problems:
        print(f"{len(problems)} problem(s)")
        return 1
    print("docs ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
