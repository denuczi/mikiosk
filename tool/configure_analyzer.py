#!/usr/bin/env python3
"""Merge generated-file exclusions without removing Flutter's platform excludes.

Flutter 3.50 may have already rewritten analysis_options.yaml during pub get.
This targeted update keeps any existing analyzer settings and avoids replacing
an entire user-modified configuration file with an old template.
"""

from pathlib import Path
import re

config = Path(__file__).resolve().parent.parent / "analysis_options.yaml"
content = config.read_text(encoding="utf-8")
lines = content.splitlines(keepends=True)

headers = [i for i, line in enumerate(lines) if re.fullmatch(r"analyzer:\s*", line)]
if len(headers) != 1:
    raise SystemExit("Expected exactly one top-level analyzer section")
start = headers[0] + 1
end = next((i for i in range(start, len(lines)) if re.match(r"^[^\s#][^:]*:", lines[i])), len(lines))

needed = ("lib/l10n/generated/**", "**/*.g.dart")
exclude = next((i for i in range(start, end) if re.match(r"^  exclude:\s*$", lines[i])), None)
if exclude is None:
    insertion = ["  exclude:\n", "    # Flutter-generated Dart files are compiled, but not linted.\n"]
    insertion.extend(f"    - '{path}'\n" for path in needed)
    lines[start:start] = insertion
else:
    # Preserve existing Flutter-managed platform exclusions (build/**, linux/**, etc.).
    finish = next((i for i in range(exclude + 1, end) if re.match(r"^  [\w-]+:", lines[i])), end)
    present = "\n".join(lines[exclude + 1:finish])
    missing = [path for path in needed if path not in present]
    lines[finish:finish] = [f"    - '{path}'\n" for path in missing]

updated = "".join(lines)
if updated != content:
    config.write_text(updated, encoding="utf-8")
    print("Updated analysis_options.yaml without replacing existing exclusions.")
else:
    print("Generated file exclusions already configured.")
