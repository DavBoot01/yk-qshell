#!/usr/bin/env python3
"""Checks the shell's translations against its QML.

A key is the English text itself (Translation.tr falls back to it), so English needs no dictionary. For each
translations/<locale>.json other than en_US it reports:

  missing  a text the dictionary does not translate, of those the QML gives Translation.tr: a literal in
           its argument (a ternary's two texts, not the terms compared), a literal given to a component
           that translates it (TRANSLATING: a PillButton's `text`), a model entry's "label";
  unused   a key no string literal of the QML holds: a text gone or reworded. A text that reaches
           Translation.tr through a property or a model (a PillButton's `text`, a tab's `label`) is a
           literal somewhere, so it counts as used; one that comes from a Plugin is listed in
           translations/external.txt.

Usage: i18n.py [--prune]   --prune drops the unused keys from every dictionary.
Exits 1 when a dictionary misses a key.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "shell"
STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def unescape(s: str) -> str:
    # A regular expression's text, say, is no JSON string: it is taken as it is.
    try:
        return json.loads('"' + s + '"')
    except json.JSONDecodeError:
        return s


# The components that hand a property of theirs to Translation.tr, and the properties: a literal given to one
# is a text to translate as much as one given to Translation.tr.
TRANSLATING = {
    "PillButton": "text", "Action": "text", "Pill": "text", "ChoiceList": "label", "Caption": "label",
    "Field": "label|hint", "SearchBox": "hint", "Choice": "placeholder",
}
# A model's entry whose label is shown through Translation.tr: { "id": …, "label": "…" }.
LABEL = re.compile(r'"label":\s*"((?:[^"\\]|\\.)*)"')


def given(text: str):
    """The literals given to a translating component's translated property, by the element they are in."""
    stack = []
    for line in text.splitlines():
        m = re.match(r"^\s*(?:delegate:\s*|\w+:\s*)?([A-Z]\w*)\s*\{", line)
        if m:
            stack.append(m.group(1))
        a = re.match(r'^\s*(\w+):\s*"((?:[^"\\]|\\.)*)"\s*$', line)
        if a and stack and a.group(1) in TRANSLATING.get(stack[-1], "").split("|"):
            yield unescape(a.group(2))
        for _ in range(line.count("}") - line.count("{") + (1 if m else 0)):
            if stack:
                stack.pop()


def compared(text: str, m: re.Match) -> bool:
    """Whether the literal `m` is a term of a comparison, or a key, rather than a text: `kind === "photo"`."""
    before, after = text[:m.start()].rstrip(), text[m.end():].lstrip()
    key = before.endswith(("{", ",")) and after.startswith(":")
    return key or before.endswith(("==", "!=", "[")) or after.startswith(("==", "!=", "]", ".", ")["))


def calls(text: str):
    """The argument text of every Translation.tr(…) call, balanced parentheses and strings respected."""
    for m in re.finditer(r"Translation\.tr\(", text):
        i, depth, quote = m.end(), 1, None
        while i < len(text) and depth:
            c = text[i]
            if quote:
                if c == "\\":
                    i += 1
                elif c == quote:
                    quote = None
            elif c in "\"'`":
                quote = c
            elif c == "(":
                depth += 1
            elif c == ")":
                depth -= 1
            i += 1
        yield text[m.end():i - 1]


def main() -> int:
    wanted, literals = set(), set()
    for path in sorted(ROOT.rglob("*.qml")):
        text = path.read_text()
        literals.update(unescape(s) for s in STRING.findall(text))
        for arg in calls(text):
            wanted.update(unescape(m.group(1)) for m in STRING.finditer(arg) if not compared(arg, m))
        wanted.update(given(text))
        wanted.update(unescape(s) for s in LABEL.findall(text))
    # A glyph, a figure with its unit ("24 h", "90°"): nothing to translate.
    wanted = {w for w in wanted if re.search(r"[A-Za-z]{2}", w)}
    external = ROOT / "translations" / "external.txt"
    for line in external.read_text().splitlines():
        if line.strip() and not line.startswith("#"):
            literals.add(line)

    prune = "--prune" in sys.argv[1:]
    failed = False
    for dictionary in sorted((ROOT / "translations").glob("*.json")):
        if dictionary.stem == "en_US":
            continue
        keys = json.loads(dictionary.read_text())
        missing = sorted(wanted - keys.keys())
        unused = sorted(keys.keys() - literals)
        for k in missing:
            print(f"{dictionary.name}: missing: {k}")
        for k in unused:
            print(f"{dictionary.name}: unused: {k}")
        print(f"{dictionary.name}: {len(missing)} missing, {len(unused)} unused", file=sys.stderr)
        failed |= bool(missing)
        if prune and unused:
            kept = {k: v for k, v in keys.items() if k not in unused}
            dictionary.write_text(json.dumps(kept, ensure_ascii=False, indent=2) + "\n")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
