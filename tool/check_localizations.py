#!/usr/bin/env python3
"""Reject untranslated application keys before running Flutter code generation."""

import json
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
arb_directory = root / "lib" / "l10n"
locales = ("en", "es", "pt")
translations = {}
problems = []
for locale in locales:
    path = arb_directory / f"app_{locale}.arb"
    try:
        contents = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        problems.append(f"Cannot parse {path}: {error}")
        continue
    if contents.get("@@locale") != locale:
        problems.append(f"Unexpected locale in {path}")
    translations[locale] = {
        key for key in contents if not key.startswith("@")
    }

if len(translations) == len(locales):
    expected = translations["en"]
    for locale in locales[1:]:
        missing = sorted(expected - translations[locale])
        extra = sorted(translations[locale] - expected)
        if missing or extra:
            problems.append(f"{locale}: missing={missing}, extra={extra}")

    references = set()
    for source in (root / "lib").rglob("*.dart"):
        if "generated" in source.parts:
            continue
        content = source.read_text(encoding="utf-8")
        references.update(
            re.findall(r"\b(?:l10n|strings|localizations)\.(\w+)\b", content)
        )
    if missing := sorted(references - expected):
        problems.append(f"Missing ARB entries for referenced strings: {missing}")

if problems:
    print("\n".join(problems), file=sys.stderr)
    sys.exit(1)

print("Localization parity and referenced-key checks passed.")
