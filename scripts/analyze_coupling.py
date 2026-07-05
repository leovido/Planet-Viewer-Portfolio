#!/usr/bin/env python3
"""Type-reference coupling analysis for the Swift codebase.

Builds a dependency graph between source files based on references to
project-declared types, then reports:

  - Efferent coupling (Ce): distinct project types a file depends on.
  - Afferent coupling (Ca): how many files depend on each declared type.
  - Instability (I = Ce / (Ce + Ca)) per file.

This is a lightweight regex-based approximation (no SourceKit needed),
which makes it runnable on any CI box. Good enough to spot hubs and
trend direction; not a substitute for a full semantic analysis.

Usage: python3 scripts/analyze_coupling.py
"""

import collections
import os
import re

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOTS = [
    os.path.join(REPO, "StarWarsFeature", "Sources"),
    os.path.join(REPO, "SWPlanetViewer"),
]

DECL_RE = re.compile(r"\b(?:class|struct|enum|protocol|actor)\s+([A-Z]\w+)")


def strip_noise(src: str) -> str:
    """Remove comments and string literals so they don't count as references."""
    src = re.sub(r"//[^\n]*", "", src)
    src = re.sub(r'"(?:[^"\\]|\\.)*"', '""', src)
    return src


def main() -> None:
    files = {}
    for root in ROOTS:
        for dirpath, _, names in os.walk(root):
            for name in names:
                if name.endswith(".swift"):
                    path = os.path.join(dirpath, name)
                    with open(path, encoding="utf-8") as fh:
                        files[path] = fh.read()

    declared = {}  # type name -> file where first declared
    for path, src in files.items():
        for match in DECL_RE.finditer(src):
            declared.setdefault(match.group(1), path)

    efferent = collections.defaultdict(set)  # file -> external types referenced
    used_by = collections.defaultdict(set)   # type -> files referencing it
    for path, src in files.items():
        body = strip_noise(src)
        for type_name, home in declared.items():
            if home == path:
                continue
            if re.search(r"\b" + type_name + r"\b", body):
                efferent[path].add(type_name)
                used_by[type_name].add(path)

    def short(path: str) -> str:
        return os.path.relpath(path, REPO)

    print("=== EFFERENT COUPLING (Ce: project types a file depends on) ===")
    for path in sorted(files, key=lambda p: -len(efferent[p])):
        if efferent[path]:
            print(f"{len(efferent[path]):3d}  {short(path)}")
            print(f"      -> {', '.join(sorted(efferent[path]))}")

    print("\n=== AFFERENT COUPLING (Ca: files depending on each type) ===")
    for type_name in sorted(declared, key=lambda t: -len(used_by[t])):
        if used_by[type_name]:
            print(f"{len(used_by[type_name]):3d}  {type_name}  (declared in {short(declared[type_name])})")

    print("\n=== INSTABILITY per file  I = Ce / (Ce + Ca) ===")
    file_ca = collections.defaultdict(int)
    for type_name, users in used_by.items():
        file_ca[declared[type_name]] += len(users)
    for path in sorted(files, key=short):
        ce, ca = len(efferent[path]), file_ca[path]
        if ce + ca:
            print(f"Ce={ce:2d} Ca={ca:2d} I={ce / (ce + ca):.2f}  {short(path)}")


if __name__ == "__main__":
    main()
