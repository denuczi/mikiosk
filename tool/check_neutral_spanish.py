#!/usr/bin/env python3
"""Prevent known Rioplatense imperatives from entering neutral Spanish copy.

This guard is deliberately narrow: it checks application translations rather
than developer comments, and it supplements human localization review.
"""

import json
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
path = root / 'lib' / 'l10n' / 'app_es.arb'
content = json.loads(path.read_text(encoding='utf-8'))
non_neutral = re.compile(
    r'\b(?:creá|ingresá|revisá|intentá|necesitás|escaneá|verificá|'
    r'cerrá|volvé|comenzá|seleccioná|agregá|quitá|guardá|tocá|'
    r'modificá|elegí|hacé|buscá|abrí|poné|podés|tenés)\b',
    re.IGNORECASE,
)
problems = [
    f'{key}: {match.group(0)}'
    for key, value in content.items()
    if not key.startswith('@') and isinstance(value, str)
    for match in non_neutral.finditer(value)
]
if problems:
    print('Non-neutral Spanish strings found:\n' + '\n'.join(problems), file=sys.stderr)
    sys.exit(1)
print('Neutral Spanish copy check passed.')
