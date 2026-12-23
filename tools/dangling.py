#!/usr/bin/env python3
"""Finds an elif/else that GDScript quietly gives to the wrong if.

    if a: x = 1; if b: x = 2
    else: x = 3                 # belongs to "if b", not to "if a"

The engine accepts it without a word, and every branch below is dead. Exit 1 when one is found.
usage: dangling.py file.gd ...   or   dangling.py --self-test
"""
import re, sys

def bare(line):
    """The line without strings and comment, so that a colon or an if inside a text does not count."""
    out, q, i = [], None, 0
    while i < len(line):
        c = line[i]
        if q:
            if c == '\\': i += 1
            elif c == q: q = None
        elif c in '"\'': q = c; out.append('S')
        elif c == '#': break
        else: out.append(c)
        i += 1
    return ''.join(out)

def scan(text):
    lines = [bare(l) for l in text.split('\n')]; bad = []
    for i, l in enumerate(lines):
        t = l.lstrip('\t'); ind = len(l) - len(t)
        if not re.match(r'(if|elif|else)\b', t): continue
        if not re.search(r';\s*(if|for|while)\b.*?:\s*\S', t) and not re.search(r'^(?:if|elif|else)\b.*?:\s+(?:if|for|while)\b.*?:\s*\S', t): continue
        j = i + 1
        while j < len(lines) and not lines[j].strip(): j += 1
        if j == len(lines): continue
        n = lines[j]; nt = n.lstrip('\t')
        if len(n) - len(nt) == ind and re.match(r'(elif|else)\b', nt): bad.append((i + 1, j + 1))
    return bad

if __name__ == '__main__':
    if sys.argv[1:] == ['--self-test']:
        assert scan('\tif a: x = 1; if b: x = 2\n\telse: x = 3') == [(1, 2)]
        assert scan('\tif a: x = 1\n\telif b: x = 2 if c else 3\n\telse: x = 3') == []
        assert scan('\tif a: x = 1; if b: x = 2\n\tx = 4') == []
        assert scan('\tif a: s = "; if b: c"\n\telse: x = 3') == []
        assert scan('\tif a: f({"x": "two" if b else "one", "y": 1})\n\telse: x = 3') == []
        print('dangling self-test PASS'); sys.exit(0)
    n = 0
    for f in sys.argv[1:]:
        for a, b in scan(open(f, encoding='utf-8').read()): n += 1; print(f'{f}:{b}: this branch belongs to the inner if of line {a}')
    print(f'dangling: {n} found'); sys.exit(1 if n else 0)
