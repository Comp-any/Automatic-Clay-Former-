#!/usr/bin/env python3
"""Checks the mod's texts. Run from the repository root; exits 1 on a problem. The build runs it first.

- every text the code uses is in assets/automaticclayformer/lang/en.json, with as many {n} places as the code passes values;
- no text, and no string in the code, has a character the game's fonts can't draw: the game has no second font to fall
  back on, so it would be an empty box (tools/game-font-chars.txt, from Comp-any/Base; a line of code with
  "font-ok: why" on it is let be, as for the marks Vintage Doctor reads and draws itself);
- no <word> or lone > in a text or a command's help: the game reads them as formatting tags. Write [word].
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PREFIX = "automaticclayformer:"
TAGS = re.compile(r"</?(?:a|br|strong|i|font|icon|itemstack|hk|code|clear)\b[^>]*>", re.I)
HELP = (".WithDescription(", ".WithAdditionalInformation(", ".WithExamples(")


def drawable():
    chars = set("\n\t")
    for line in open(os.path.join(ROOT, "tools", "game-font-chars.txt"), encoding="utf-8").read().splitlines():
        if line.startswith("#"):
            continue
        for word in line.split():
            first, _, last = word.partition("-")
            chars.update(chr(c) for c in range(int(first, 16), int(last or first, 16) + 1))
    return chars


def undrawable(text, ok):
    return " ".join("%s (U+%04X)" % (c, ord(c)) for c in sorted(set(text) - ok))


def calls(text, name):
    """Every call name(...) in text, as its list of top-level arguments."""
    for m in re.finditer(r"(?<![\w.])" + re.escape(name) + r"\(", text):
        i = m.end()
        depth, args, cur, in_str, esc = 1, [], "", None, False
        while i < len(text) and depth > 0:
            c = text[i]
            if in_str:
                cur += c
                if esc:
                    esc = False
                elif c == "\\":
                    esc = True
                elif c == in_str:
                    in_str = None
            elif c in "\"'":
                in_str = c
                cur += c
            elif c in "([{":
                depth += 1
                cur += c
            elif c in ")]}":
                depth -= 1
                if depth > 0:
                    cur += c
            elif c == "," and depth == 1:
                args.append(cur.strip())
                cur = ""
            else:
                cur += c
            i += 1
        if cur.strip():
            args.append(cur.strip())
        yield text.count("\n", 0, m.start()) + 1, args


def literals(expr):
    return re.findall(r'"((?:[^"\\]|\\.)*)"', expr)


def needed(value):
    found = [int(n) for n in re.findall(r"\{(\d+)\}", value)]
    return max(found) + 1 if found else 0


def main():
    lang = json.load(open(os.path.join(ROOT, "assets", "automaticclayformer", "lang", "en.json"), encoding="utf-8"))
    problems, used = [], set()
    ok = drawable()

    for key, value in lang.items():
        if undrawable(value, ok):
            problems.append("en.json: %s has %s, which the game's font may not have: an empty box in the game" % (key, undrawable(value, ok)))
        if re.search(r"<|>", TAGS.sub("", value)):
            problems.append("en.json: %s has < or > that isn't a formatting tag: the game reads it as one (write [word])" % key)

    for folder, _, files in os.walk(os.path.join(ROOT, "src")):
        for f in files:
            if not f.endswith(".cs"):
                continue
            path = os.path.join(folder, f)
            rel = os.path.relpath(path, ROOT)
            text = open(path, encoding="utf-8").read()

            # Every "automaticclayformer:key" written anywhere must exist, except ids that aren't texts (const strings)
            for number, line_text in enumerate(text.splitlines(), 1):
                strings = "".join(literals(line_text))
                if "font-ok:" not in line_text and undrawable(strings, ok):
                    problems.append("%s:%d: the game's font may not have %s" % (rel, number, undrawable(strings, ok)))
                if any(h in line_text for h in HELP) and re.search(r"[<>]", strings):
                    problems.append("%s:%d: < or > in a command's help text (write [id])" % (rel, number))
                if "const string" in line_text:
                    continue
                for key in re.findall(r'"' + re.escape(PREFIX) + r'([a-z0-9-]+)"', line_text):
                    used.add(key)
                    if key not in lang:
                        problems.append("%s: %s%s is not in en.json" % (rel, PREFIX, key))

            # T(lang, "key", args...) in DoctorBridge; Lang.Get("mod:key", args...); Lang.GetL(lang, "mod:key", args...)
            checks = [("T", 1, ""), ("Lang.Get", 0, PREFIX), ("Lang.GetL", 1, PREFIX)]
            for name, key_index, prefix in checks:
                for line, args in calls(text, name):
                    if len(args) <= key_index:
                        continue
                    passed = len(args) - key_index - 1
                    for lit in literals(args[key_index]):
                        if prefix and not lit.startswith(prefix):
                            continue
                        key = lit[len(prefix):] if prefix else lit
                        if not key:
                            continue   # a key built from parts, like PREFIX + key in T itself
                        if name == "T" and not re.fullmatch(r"[a-z0-9-]+", key):
                            continue
                        used.add(key)
                        if key not in lang:
                            problems.append("%s:%d: %s is not in en.json" % (rel, line, key))
                        elif needed(lang[key]) > passed:
                            problems.append("%s:%d: %s needs %d value(s), the code passes %d" % (rel, line, key, needed(lang[key]), passed))

    # Lang keys in the JSON file Vintage Doctor reads
    doctor_json = os.path.join(ROOT, "assets", "automaticclayformer", "config", "vintagedoctor.json")
    if os.path.exists(doctor_json):
        def walk(node):
            if isinstance(node, dict):
                for v in node.values():
                    yield from walk(v)
            elif isinstance(node, list):
                for v in node:
                    yield from walk(v)
            elif isinstance(node, str) and node.startswith(PREFIX) and " " not in node:
                yield node[len(PREFIX):]
        for key in walk(json.load(open(doctor_json, encoding="utf-8"))):
            used.add(key)
            if key not in lang:
                problems.append("assets/automaticclayformer/config/vintagedoctor.json: %s%s is not in en.json" % (PREFIX, key))

    print("%d texts in en.json, %d used by the code" % (len(lang), len(used)))
    for p in problems:
        print("::error title=Texts::" + p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
