#!/usr/bin/env python3
"""Fail if any Rust dependency cannot ship in a closed-source commercial game.

The game may be sold, so nothing under audio/ may depend on GPL, LGPL or AGPL
code (see docs/vision.md). This reads every crate Cargo resolves for the audio
workspace and checks its licence against the list below. A crate passes if at
least one way of reading its licence expression uses only allowed licences.

    tools/licenses.py            check, print only problems
    tools/licenses.py --list     also print every dependency and its licence
"""

import json
import re
import subprocess
import sys
from pathlib import Path

MANIFEST = Path(__file__).resolve().parent.parent / "audio" / "Cargo.toml"

# Licences that allow closed-source commercial distribution. MPL-2.0 only asks
# that changes to the MPL-licensed files themselves stay open.
ALLOWED = {
    "0BSD",
    "Apache-2.0",
    "Apache-2.0 WITH LLVM-exception",
    "BSD-2-Clause",
    "BSD-3-Clause",
    "BSL-1.0",
    "CC0-1.0",
    "ISC",
    "MIT",
    "MIT-0",
    "MPL-2.0",
    "Unicode-3.0",
    "Unlicense",
    "Zlib",
}


def allowed(expression: str) -> bool:
    """Evaluate an SPDX expression: OR needs one side allowed, AND needs both."""
    tokens = re.findall(r"\(|\)|[^\s()]+", expression.replace("/", " OR "))
    position = 0

    def peek() -> str | None:
        return tokens[position] if position < len(tokens) else None

    def take() -> str:
        nonlocal position
        position += 1
        return tokens[position - 1]

    def either() -> bool:
        result = both()
        while peek() == "OR":
            take()
            result = both() or result
        return result

    def both() -> bool:
        result = single()
        while peek() == "AND":
            take()
            result = single() and result
        return result

    def single() -> bool:
        if peek() == "(":
            take()
            result = either()
            if peek() == ")":
                take()
            return result
        name = take()
        if peek() == "WITH":
            take()
            name = f"{name} WITH {take()}"
        return name in ALLOWED

    try:
        result = either()
    except IndexError:
        return False
    return result and position == len(tokens)


def main() -> int:
    metadata = json.loads(
        subprocess.run(
            ["cargo", "metadata", "--format-version", "1", "--manifest-path", str(MANIFEST)],
            check=True,
            capture_output=True,
            text=True,
        ).stdout
    )
    ours = set(metadata["workspace_members"])
    packages = sorted(
        (p for p in metadata["packages"] if p["id"] not in ours),
        key=lambda p: p["name"],
    )

    problems = []
    for package in packages:
        licence = package.get("license")
        label = f"{package['name']} {package['version']}"
        if "--list" in sys.argv:
            print(f"{label}: {licence}")
        if not licence or not allowed(licence):
            problems.append(f"{label}: {licence or 'no licence stated'}")

    if problems:
        print("dependencies whose licence is not on the allowed list:", file=sys.stderr)
        for problem in problems:
            print(f"  {problem}", file=sys.stderr)
        return 1
    print(f"{len(packages)} Rust dependencies, all on the allowed licence list")
    return 0


if __name__ == "__main__":
    sys.exit(main())
