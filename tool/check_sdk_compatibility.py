#!/usr/bin/env python3
"""Reject known Flutter 3.50 migration regressions before Dart analysis.

The l10n generator owns lib/l10n/generated; its deprecations must not be
corrected by editing generated files, which are rewritten on every build.
"""

from pathlib import Path
import re
import sys

root = Path(__file__).resolve().parent.parent
errors: list[str] = []

for subtree in (root / "lib", root / "test"):
    for source in subtree.rglob("*.dart"):
        if "generated" in source.relative_to(root).parts or source.name.endswith(".g.dart"):
            continue
        content = source.read_text(encoding="utf-8")
        if re.search(r"import\s+['\"]package:flutter/(material|cupertino)\.dart['\"]", content):
            errors.append(f"{source.relative_to(root)} uses a deprecated Flutter design import")

l10n_config = (root / "l10n.yaml").read_text(encoding="utf-8")
if "synthetic-package" in l10n_config:
    errors.append("l10n.yaml contains the removed synthetic-package setting")

for source in ((root / "README.md"), *(root / ".github" / "workflows").glob("*.yml")):
    if "--delete-conflicting-outputs" in source.read_text(encoding="utf-8"):
        errors.append(f"{source.relative_to(root)} uses a removed build_runner flag")

pubspec = (root / "pubspec.yaml").read_text(encoding="utf-8")
for package, version in {"material_ui": "1.11.1", "cupertino_ui": "1.1.7"}.items():
    if not re.search(rf"^\s+{package}:\s+{re.escape(version)}\s*$", pubspec, flags=re.MULTILINE):
        errors.append(f"pubspec.yaml must pin {package} to {version}")

if '"3.50.0"' not in (root / ".fvmrc").read_text(encoding="utf-8"):
    errors.append(".fvmrc must pin Flutter 3.50.0")

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)
print("Flutter 3.50 compatibility check passed.")
