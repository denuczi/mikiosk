#!/usr/bin/env python3
"""Reject imports from another feature's persistence or presentation layer.

This is a lightweight guard, not a substitute for Dart's analyzer or tests.
"""

import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
features = root / "lib" / "features"
regex = re.compile(r"^\s*import\s+['\"]([^'\"]+)['\"]", re.MULTILINE)
violations = []
for source in features.rglob("*.dart"):
    if source.name.endswith(".g.dart"):
        continue
    owner = source.relative_to(features).parts[0]
    for raw_import in regex.findall(source.read_text(encoding="utf-8")):
        if raw_import.startswith("package:kiosk_pos/features/"):
            suffix = raw_import.split("package:kiosk_pos/features/", 1)[1]
            parts = pathlib.PurePosixPath(suffix).parts
            if len(parts) >= 3 and parts[0] != owner and parts[1] in ("data", "presentation"):
                violations.append(f"{source.relative_to(root)} imports {raw_import}")
            continue
        if raw_import.startswith("."):
            target = (source.parent / raw_import).resolve()
            try:
                relative = target.relative_to(features)
            except ValueError:
                continue
            parts = relative.parts
            if len(parts) >= 3 and parts[0] != owner and parts[1] in ("data", "presentation"):
                violations.append(f"{source.relative_to(root)} imports {raw_import}")
if violations:
    print("\n".join(violations), file=sys.stderr)
    sys.exit(1)
print("Import boundary check passed.")
