"""Phase 1 dependency source of truth (R2). Prints the matrix used in docs/13, checks it, exits non-zero on any failure."""
import sys; sys.dont_write_bytecode=True
import copy
# gate: owner decisions that block a task. T00 uses the one canonical set; check_docs.py compares it with Master ch. 27.
P1_SET=('OD-01','OD-02','OD-08','OD-10','OD-11','OD-15','OD-16','OD-17')
GATE={'T00':P1_SET,'T11':('OD-19',),'T18':('OD-07','OD-18'),'T19':('OD-11',)}
T={ # id:(title, deps, gating note)
'T00':('工具鏈、儲存、備份演練',[],'P1 批准；P1 阻擋集合'),'T01':('專案骨架、測試 gate',['T00'],''),
'T02':('素材入口、授權、retarget',['T01'],'備份 interlock'),'T03':('候選角色與 shader',['T02','T19'],''),'T04':('Motor、鍵盤／手掣輸入',['T01'],''),
'T05':('Ball solver、計分',['T01'],''),'T06':('Jolt A/B',['T05'],''),'T07':('球權、replay（sim 部分）',['T05'],''),
'T08':('移動動畫',['T02','T04'],''),'T09':('IK',['T03','T08'],''),'T10':('運球、換手',['T07','T09'],''),
'T11':('跳投（headless＋Mac）',['T07','T09'],'OD-19 目標矩陣'),'T12':('上籃',['T10','T11'],''),'T13':('入樽',['T10','T11'],''),
'T14':('iPhone 觸控、鏡頭、lifecycle',['T03','T10','T11'],''),'T15':('效能與聲音正式量度',['T12','T13','T14','T23'],''),
'T16':('Web',['T14','T15'],'Owner 裝置'),'T17':('Evidence bundle',['T06','T12','T13','T15','T16','T20','T21'],''),
'T18':('Preview pipeline',['T16'],'獨立部署授權；不屬 G1'),'T19':('iOS export、signing、安裝',['T01'],'Xcode；OD-11 Apple ID'),
'T20':('傳球台架',['T07','T09'],''),'T21':('Owner 真機 50 球',['T11','T12','T13','T14'],'Owner'),'T22':('獨立審核（QA-005）',['T17'],'非作者 session'),
'T23':('早期六角色效能替身',['T03'],'')}
def up(T,t,a=None):
    a=set() if a is None else a
    for d in T[t][1]:
        if d not in a: a.add(d); up(T,d,a)
    return a
def waves(T):
    seen=[]; left=dict(T); w=[]
    while left:
        r=[t for t in left if all(d in seen for d in T[t][1])]
        if not r: return None
        w.append(r); seen+=r; [left.pop(t) for t in r]
    return w
def checks(T,gate=GATE):
    if waves(T) is None: return [('no cycle, no unknown task',False)]
    u=lambda t:up(T,t); c=[('no cycle, no unknown task',True)]
    c+=[(t+' has T19 (iOS install) upstream','T19' in u(t)) for t in ('T03','T14','T15','T21','T23')]
    c+=[('T15 dunk/layup replay after T12, T13',{'T12','T13'}<=u('T15')),('T16 audio after T15','T15' in u('T16')),('T21 owner test after touch T14','T14' in u('T21')),
        ('T21 rates hand change, layup and dunk: T10, T12, T13 upstream',{'T10','T12','T13'}<=u('T21')),('T17 includes T06 and every G1 task',set(T)-{'T17','T18','T22'}<=u('T17')),
        ('T22 after T17','T17' in u('T22')),('T18 not upstream of G1','T18' not in u('T22')),('T00 carries the whole P1 blocking set',tuple(gate.get('T00',()))==P1_SET),('T11 waits for OD-19',gate.get('T11')==('OD-19',)),
        ('T18 needs OD-07 and OD-18',set(gate.get('T18',()))=={'OD-07','OD-18'})]
    return c
def matrix(T):
    k=sorted(T); return '| 依賴→ | '+' | '.join(x[1:] for x in k)+' |\n|---|'+':-:|'*len(k)+'\n'+'\n'.join('| **%s** | '%t+' | '.join('●' if d in T[t][1] else ('○' if d in up(T,t) else ('—' if d==t else '')) for d in k)+' |' for t in k)
def without(t,d): m=copy.deepcopy(T); m[t]=(m[t][0],[x for x in m[t][1] if x!=d],m[t][2]); return m
def plus(t,d): m=copy.deepcopy(T); m[t]=(m[t][0],m[t][1]+[d],m[t][2]); return m
if __name__=='__main__':
    ok=True; bad=lambda C:[n for n,c in C if not c]
    print('tasks',len(T),'direct edges',sum(len(v[1]) for v in T.values()))
    for i,w in enumerate(waves(T) or []): print('wave',i,' '.join(w))
    for n,c in checks(T): ok&=c; print(('PASS ' if c else 'FAIL ')+n)
    print('--- planted defects must be rejected')
    M=[('T21 without '+d,without('T21',d),GATE) for d in ('T12','T13','T14')]+[('T15 without T12',without('T15','T12'),GATE),('T17 without T06',without('T17','T06'),GATE),('cycle T05 -> T17',plus('T05','T17'),GATE)]
    M+=[('T00 gate without '+d,T,{**GATE,'T00':tuple(x for x in P1_SET if x!=d)}) for d in ('OD-11','OD-17')]
    for n,m,g in M: b=bad(checks(m,g)); ok&=bool(b); print(('PASS ' if b else 'FAIL ')+'rejected: '+n,b)
    print(matrix(T)); print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
