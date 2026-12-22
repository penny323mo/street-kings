import sys; sys.dont_write_bytecode=True
R=[];rows=[l.rstrip('\n').split('|') for l in open('requirements.txt',encoding='utf8') if l.strip() and not l.startswith('#')]
for r in rows: assert len(r)==15,(len(r),r[0])
K=['id','title','pri','phase','deps','purpose','func','nfr','edge','ac','method','ev','spec','arch','tasks']
R=[dict(zip(K,r)) for r in rows]; ids={r['id'] for r in R}; assert len(ids)==len(R)
for r in R:
    for d in r['deps'].split(','):
        if d!='—' and d not in ids: sys.exit(f"bad dep {r['id']} {d}")
def cyc():
    g={r['id']:[d for d in r['deps'].split(',') if d!='—'] for r in R};st={}
    def v(n,p):
        if st.get(n)==1: sys.exit('cycle '+'>'.join(p+[n]))
        if st.get(n)==2:return
        st[n]=1
        for m in g[n]:v(m,p+[n])
        st[n]=2
    for n in g:v(n,[])
cyc()
DONE={'QA-003','STOR-001','STOR-002','GOV-001','GOV-002','GOV-003','QA-005'}
def st(i): return 'PHASE 0 部分已執行，等待獨立覆審' if i in DONE else 'PROPOSED — 未實作、未驗證'
A={'CORE':'核心玩法','PHYS':'物理','ANIM':'動畫','AI':'AI','ART':'美術與素材','INPUT':'輸入','UI':'介面與鏡頭','AUDIO':'音訊','PERF':'效能','SAVE':'存檔與復原','NET':'連線','QA':'品質與證據','WEB':'Web 與版本','STOR':'儲存','GOV':'治理與基礎設施'}
from collections import Counter
cp=Counter(r['pri'] for r in R);ca=Counter(r['id'].rsplit('-',1)[0] for r in R)
tc=lambda i:'TC-'+i
o=[f"""# 02 — Master Requirements

版本 0.2-R2（PROPOSED）｜2026-12-22｜共 **{len(R)}** 項：P0 {cp['P0']}、P1 {cp['P1']}、P2 {cp['P2']}、P3 {cp['P3']}。

需求基線狀態：**PROPOSED，尚未獲 Owner 批准。** 在批准前，任何門檻都可以在審核中修改；批准後按 `13` §3 Change Control。

R1、R2 改動見 `change-requests/README.md`；v0.1 原文保存在 tag `phase0-submitted-v0.1`。

## 使用方法
- 完整 ID 為 `REQ-<類別>-<編號>`。原指令的 12 類全部保留，另加 `WEB`、`STOR`、`GOV` 以承載 Amendment 001。
- 每項有一個主測試 `TC-<類別>-<編號>`；細分案例加後綴，例如 `TC-PHYS-003-a`。
- Evidence 等級 E1–E5 見 `11` §4。所列數值是驗收門檻，不是現有成績。
- 狀態流程：`PROPOSED → APPROVED → SPECIFIED → IN_PROGRESS → IMPLEMENTED → VERIFIED → ACCEPTED`；另有 `BLOCKED`、`DEFERRED`、`WITHDRAWN`。只有 Owner 可設定 `ACCEPTED`。

| 類別 | 數量 |
|---|---:|
"""+''.join(f"| {k} {A[k]} | {v} |\n" for k,v in ca.items())]
cur=None
for r in R:
    c=r['id'].rsplit('-',1)[0]
    if c!=cur:o.append(f"\n## {c} — {A[c]}\n");cur=c
    dep='、'.join('REQ-'+d for d in r['deps'].split(',')) if r['deps']!='—' else '—'
    o.append(f"""
### REQ-{r['id']} — {r['title']}

| 欄位 | 內容 |
|---|---|
| Description | {r['title']}。{r['func']} |
| Purpose | {r['purpose']} |
| Priority／Phase | {r['pri']}／{r['phase'].replace(',','、')} |
| Dependencies | {dep} |
| Functional spec | {r['func']}；詳見 `{r['spec']}` |
| Non-functional | {r['nfr']} |
| Edge cases | {r['edge']} |
| Acceptance criteria | {r['ac']} |
| Test case | {tc(r['id'])} |
| Verification | {r['method']} |
| Evidence | {r['ev'].replace(',','、')} |
| Status | {st(r['id'])} |
""")
o.append("""
## 附錄 — 功能規格範本
`SPEC-<AREA>-<NNN>` 必須有：對應 REQ、背景、行為、資料與介面、狀態轉換、邊界條件、錯誤處理、效能預算、AC 與 TC、證據、未決事項、版本紀錄。未滿足 `13` §2 Definition of Ready 不可開始實作。
""")
open('../../../02-MASTER-REQUIREMENTS.md','w',encoding='utf8').write(''.join(o))
t=[f"""# 15 — Requirements Traceability Matrix

版本 0.2-R2（PROPOSED）｜2026-12-22｜{len(R)} 項需求。與 `02-MASTER-REQUIREMENTS.md` 由同一份資料產生：`evidence/phase0-r2/gen/`。

「Evidence」一欄目前表示**所需**證據等級；除 Phase 0 基礎設施外沒有任何證據存在。P2–P8 的細 task 會在該 Phase 前重新基線化。

| Requirement | Pri | Phase | Specification | Architecture | Task | Test | Evidence 需要 | Review | Owner |
|---|---|---|---|---|---|---|---|---|---|
"""]
for r in R:t.append(f"| REQ-{r['id']} {r['title']} | {r['pri']} | {r['phase'].replace(',','、')} | {r['spec']} | {r['arch']} | {r['tasks']} | {tc(r['id'])} | {r['ev'].replace(',','、')} | PENDING | PENDING |\n")
t.append("""
## 覆蓋檢查規則
1. 每項需求最少有一個 spec、task、test、AC 及 evidence 等級。
2. 每個 P1 task 必須引用最少一項需求（見 `13`）。
3. 需求作廢時保留編號並標 `WITHDRAWN`，不可重用。
4. 改變 AC 後，舊 evidence 自動失效，須重新驗證。

## 原指令章節覆蓋
| 指令 | 交付位置 |
|---|---|
| §0 治理 | AGENTS、`13`、`17` |
| §1 願景 | `00` |
| §2 平台與技術 | `03`、`22`、ADR |
| §3 玩法 | `01` |
| §4 角色 | `01A` |
| §5 物理 | `07` |
| §6 動畫 | `06` |
| §7 AI | `08` |
| §8 美術 | `05` |
| §9 素材 | `10`、`18` |
| §10 操作鏡頭 | `09` |
| §11 模式 | `01` §8–10 |
| §12 架構 | `04` |
| §13 多人 | Master 第 17 章 |
| §14 效能 | `12` |
| §15 QA | `11` |
| §16 SDD | `02`、`13`、本文件 |
| §17 Roadmap | `13` |
| §18 成本風險 | `13` §8、`14`、Master 第 23 章 |
| §19 交接 | AGENTS、`state/`、`13` §6 |
| §20–22 交付與自審 | Master、`reviews/` |
| Amendment §2–§9 | `16`–`22` |
| Amendment §11 | `evidence/PHASE-0-INFRASTRUCTURE.md` |
""")
open('../../../15-TRACEABILITY-MATRIX.md','w',encoding='utf8').write(''.join(t))
print(len(R),dict(cp),dict(ca)); 
import re
print(sorted({x for r in R for x in re.findall(r'P[0-3]-T\d+',r['tasks'])}))
