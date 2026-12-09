#!/usr/bin/env python3
"""Her ATLAS of 5,790 Pure Water Basic Steam FET cards, from The QFNs Book (Maria's, vols I-III) to a data file.

    python3 -I tools/fet_atlas.py <entropy-ai-pulse>/sources/maria/qfns-book > assets/data/fet_atlas.json

The book's text (pdftotext) sets the cards two to a page row: each line holds the left card's line, a gap, and the right
card's line. The right column starts where the row's second "★ FET-" header starts; a line is split at its first run of
spaces that ends at or after that column (less a little: her Thai, Mongolian and Tibetan text shifts the columns), and
each card's lines are joined and read by its labels:

  ★ FET-0007 [0x1849E3CF] Quartz [◈ MACHINE: MONIAC Hydraulic / Dynamo]    the number, id, title (two lines), kingdom
  PKG & ORTHO: L8:PLL22 (0μC, Mask 0x378) • YI #04 Chien(Modesty)           her package layer, charge, YI hexagram
  [Qian:Heaven×Xun:Wind] • KR 명 (EDO 6/22) | …                              the two trigrams, the EDO-22 step
  Work: 6,500,822 μJ • Rec: (3,5,1)                                          work, the three-figure Rec
  Tube DUG 12AX7                                                             the guardian's tube
  ATLAS_P00_L0_YI08_D2_Gurney_Vol1_CONS_S0001                                her identifier (WP 20.9): D1..D7 her galvanic
                                                                             duality (its stem: one of her seven engines),
                                                                             the LISP verb, S = the study's number
  3AC WIRING: By 0x18490001 → WMQ(30 'a')/CONS …                             the half: WMQ 30 'a' Zorse, 32 'd' Turtle
  ⛨ GUARDIAN: JPN 水位律動器 • TIB …                                          the guardian's Japanese name

Every field is hers, as printed; a field the text does not give stays null (never guessed). Read-only on the book.
"""
import json
import re
import sys
from pathlib import Path

HEAD = re.compile(r"★ FET-(\d{4})")
KINGDOM = {"❖": "plant", "◈": "machine", "▲": "animal", "✦": "fungal"}


def split_line(line: str, col: int):
    """(left, right) of one book line, the right column starting near `col`."""
    if col is None or len(line.rstrip()) < col - 6:
        return line, ""
    for m in re.finditer(r" {2,}", line):
        if m.end() >= col - 6:
            return line[: m.start()], line[m.end():]
    return line, ""


def cards_of(text: str):
    out = []
    left = right = None
    col = None
    for line in text.splitlines():
        heads = list(HEAD.finditer(line))
        if heads and heads[0].start() < 6:
            for c in (left, right):
                if c:
                    out.append(c)
            col = heads[1].start() if len(heads) > 1 else None
            l, r = split_line(line, col) if col else (line, "")
            left, right = [l], ([r] if r else None)
            continue
        if left is None:
            continue
        l, r = split_line(line, col)
        left.append(l)
        if right is not None and r:
            right.append(r)
    for c in (left, right):
        if c:
            out.append(c)
    return out


GAP = re.compile(r" {3,}")


def parse(lines):
    first = lines[0]
    m = re.match(r"★ FET-(\d{4}) \[(0x[0-9A-Fa-f]+)\]\s*(.*)$", first.strip())
    if not m:
        return None
    n = int(m.group(1))
    rest = m.group(3)
    # Title and badge: "Quartz   [◈ MACHINE: MONIAC" then "Meniscus Optical Refractometry &   Hydraulic / Dynamo]".
    bi = rest.find("[")
    title = rest[:bi].strip() if bi >= 0 else rest.strip()
    badge = rest[bi + 1:].strip() if bi >= 0 else ""
    if len(lines) > 1 and "]" not in badge:
        parts = [p for p in GAP.split(lines[1].strip()) if p]
        if parts and not parts[0].startswith("PAR_"):
            if len(parts) >= 2:
                title += " " + parts[0]
                badge += " " + parts[1]
            elif parts[0].endswith("]"):
                badge += " " + parts[0]
            else:
                title += " " + parts[0]
    elif len(lines) > 1:
        parts = [p for p in GAP.split(lines[1].strip()) if p]
        if parts and not parts[0].startswith(("PAR_", "ATLAS_")):
            title += " " + parts[0]
    badge = badge.rstrip("]").strip()
    sym = badge[:1]
    kingdom = KINGDOM.get(sym)
    role = badge[1:].split(":", 1)[1].split("]")[0].strip() if ":" in badge else None
    body = " ".join(s.strip() for s in lines)
    body = re.sub(r"\s+", " ", body)

    def grab(rx, cast=str):
        mm = re.search(rx, body)
        return None if not mm else cast(mm.group(1))

    pkg = re.search(r"PKG & ORTHO: (L\d+):(\S+) \((\d+)\s*μC, Mask (0x[0-9A-Fa-f]+)\) • YI #(\d+) ([^\s\[]+)", body)
    tri = re.search(r"\[([A-Za-z]+):([A-Za-z]+)×([A-Za-z]+):([A-Za-z]+)\]", body)
    rec = re.search(r"Rec: \((\d+),\s*(\d+),\s*(\d+)\)", body)
    work = grab(r"Work: ([\d,]+) μJ", lambda s: int(s.replace(",", "")))
    tube = re.search(r"Tube ([A-Z]{2,4}) ([0-9A-Z]{2,6})", body)
    ident = re.search(r"ATLAS_P\d+_L\d_YI\d+_D([1-7])_([A-Za-z]+)_\S*?_(CAR|CDR|CONS|EVAL|APPLY|QUOTE|LAMBDA|DEFUN)_S(\d{4})", body)
    if ident and int(ident.group(4)) != n:
        ident = None  # the identifier's study number must be the card's own
    half = re.search(r"WMQ\((\d+) '([a-z])'\)", body)
    guard = re.search(r"GUARDIAN: JPN (\S+)", body)
    return {
        "n": n,
        "id": m.group(2).upper().replace("0X", "0x"),
        "title": re.sub(r"\s+", " ", title).strip(),
        "kingdom": kingdom,
        "role": role,
        "layer": pkg.group(1) if pkg else None,
        "pkg": pkg.group(2) if pkg else None,
        "uc": int(pkg.group(3)) if pkg else None,
        "yi": int(pkg.group(5)) if pkg else None,
        "yi_name": pkg.group(6) if pkg else None,
        "upper": f"{tri.group(1)}:{tri.group(2)}" if tri else None,
        "lower": f"{tri.group(3)}:{tri.group(4)}" if tri else None,
        "edo": grab(r"EDO (\d+)/22", int),
        "work": work,
        "rec": [int(rec.group(1)), int(rec.group(2)), int(rec.group(3))] if rec else None,
        "tube": f"{tube.group(1)} {tube.group(2)}" if tube else None,
        "duality": int(ident.group(1)) if ident else None,
        "stem": ident.group(2) if ident else None,
        "verb": ident.group(3) if ident else None,
        "half": half.group(2) if half else None,
        "guardian": guard.group(1) if guard else None,
    }


def main():
    root = Path(sys.argv[1])
    cards = {}
    for v in (1, 2, 3):
        text = (root / f"the_qfns_book_vol{v}.txt").read_text(encoding="utf-8")
        for lines in cards_of(text):
            c = parse(lines)
            if c and c["n"] not in cards:
                cards[c["n"]] = c
    rows = [cards[k] for k in sorted(cards)]
    fields = ["n", "id", "title", "kingdom", "role", "layer", "pkg", "uc", "yi", "yi_name", "upper", "lower", "edo", "work", "rec", "tube",
              "duality", "stem", "verb", "half", "guardian"]
    missing = {f: sum(1 for r in rows if r[f] is None) for f in fields}
    print(json.dumps({
        "source": "The QFNs Book, vols I-III (Maria Rahel Varnhagen): her ATLAS of Pure Water Basic Steam FET cards, read by tools/fet_atlas.py",
        "count": len(rows),
        "missing": missing,
        "fields": fields,
        "cards": [[r[f] for f in fields] for r in rows],
    }, ensure_ascii=False, separators=(",", ":")))


if __name__ == "__main__":
    main()
