#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Build the compact Chinese lexicon used by the keyboard extension.

Frequency source : wordfreq (large_zh, probabilities)
Pinyin source    : pypinyin (handles 多音字 in common phrases)

Output (UTF-8, tab separated):
    line 1 : #syllables<TAB>a,ai,an,...
    line 2+: pinyin<TAB>word<TAB>freq
"""

import os
import re
import sys
import argparse

CJK = re.compile(r"^[\u4e00-\u9fff]+$")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--limit", type=int, default=26000)
    args = ap.parse_args()

    from pypinyin import pinyin, Style
    from wordfreq import get_frequency_dict

    freq_map = get_frequency_dict("zh")
    rows = []
    for word, prob in freq_map.items():
        if not CJK.match(word) or not (1 <= len(word) <= 4):
            continue
        rows.append((word, prob))
    rows.sort(key=lambda r: -r[1])
    print("candidates", len(rows))
    print("cutoff prob", rows[min(args.limit, len(rows)) - 1][1])

    syllables = set()
    syl_weight = {}
    entries = []
    for word, prob in rows:
        if len(entries) >= args.limit:
            break
        try:
            py = pinyin(word, style=Style.NORMAL, heteronym=False, errors="ignore")
        except Exception:
            continue
        if len(py) != len(word):
            continue
        syls = [p[0] for p in py]
        if any((not s) or (not s.isascii()) or (not s.isalpha()) or len(s) > 6 for s in syls):
            continue
        freq = max(1, int(prob * 1e9))
        for s in syls:
            syllables.add(s)
            syl_weight[s] = syl_weight.get(s, 0) + freq
        entries.append(("".join(syls), word, freq))

    with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("#syllables\t" + ",".join(sorted(syllables)) + "\n")
        weights = ",".join(f"{s}:{int(round((__import__('math').log10(1 + w))))}"
                           for s, w in sorted(syl_weight.items()))
        fh.write("#weights\t" + weights + "\n")
        for joined, word, freq in entries:
            fh.write(f"{joined}\t{word}\t{freq}\n")

    print("entries", len(entries))
    print("syllables", len(syllables))
    print("size", os.path.getsize(args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
