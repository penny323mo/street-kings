#!/usr/bin/env python3
"""Counts requirement states in docs/23 and writes them, with the given task notes, to state/progress.json. usage: tools/progress.py [key=value ...]  keys: task, next, blockers, reported, next_report, build"""
import collections, datetime, json, os, re, subprocess, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); P = R + '/state/progress.json'
git = lambda *a: subprocess.run(['git', *a], cwd=R, capture_output=True, text=True, check=True).stdout.strip()
n = collections.Counter()
for l in open(R + '/docs/23-VERIFICATION-STATUS.md', encoding='utf8'):
    m = re.match(r'\| ([A-Z]+-\d{3}(?:、\d{3})*) \| \**([^|*]+?)\** \|', l)
    if m: n[m[2]] += m[1].count('、') + 1
KNOWN = {'達標', '模擬達標', '待真人', '待真機', '部分', '未達', '未做', '範圍外', '範圍變更'}
if set(n) - KNOWN or sum(n.values()) != 98: sys.exit(f'progress: unexpected states {dict(n)}, {sum(n.values())} requirements')
d = json.load(open(P)) if os.path.exists(P) else {}
now = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=8))).strftime('%Y-%m-%d %H:%M'); start = git('log', '--reverse', '--format=%cI').split('\n')[0]
d.update(updated=now + ' UTC+8', phase=7, first_commit=start, commit=git('rev-parse', '--short', 'HEAD'), requirements=dict(n), in_scope=98 - n['範圍外'] - n['範圍變更'], verified=n['達標'] + n['模擬達標'], built_awaiting_people_or_device=n['待真人'] + n['待真機'], partly_met=n['部分'], open=n['未達'] + n['未做'])
d.update(a.split('=', 1) for a in sys.argv[1:]); json.dump(d, open(P, 'w'), ensure_ascii=False, indent=1); print(json.dumps(d, ensure_ascii=False, indent=1))
