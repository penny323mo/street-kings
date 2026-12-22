"""Phase 1 dependency source of truth. Prints the matrix used in docs/13 and checks it."""
T={ # id:(title, deps, gating note)
'T00':('工具鏈、儲存、備份演練',[],'P1 批准；OD-01/02/08/10/15/16'),'T01':('專案骨架、測試 gate',['T00'],''),
'T02':('素材入口、授權、retarget',['T01'],'備份 interlock'),'T03':('候選角色與 shader',['T02','T19'],''),'T04':('Motor、鍵盤／手掣輸入',['T01'],''),
'T05':('Ball solver、計分',['T01'],''),'T06':('Jolt A/B',['T05'],''),'T07':('球權、replay（sim 部分）',['T05'],''),
'T08':('移動動畫',['T02','T04'],''),'T09':('IK',['T03','T08'],''),'T10':('運球、換手',['T07','T09'],''),
'T11':('跳投（headless＋Mac）',['T07','T09'],'OD-19 目標矩陣'),'T12':('上籃',['T10','T11'],''),'T13':('入樽',['T10','T11'],''),
'T14':('iPhone 觸控、鏡頭、lifecycle',['T03','T10','T11'],''),'T15':('效能與聲音正式量度',['T12','T13','T14','T23'],''),
'T16':('Web',['T14','T15'],'Owner 裝置'),'T17':('Evidence bundle',['T06','T12','T13','T15','T16','T20','T21'],''),
'T18':('Preview pipeline',['T16'],'獨立部署授權；不屬 G1'),'T19':('iOS export、signing、安裝',['T01'],'Xcode；OD-11 Apple ID'),
'T20':('傳球台架',['T07','T09'],''),'T21':('Owner 真機 50 球',['T11','T14'],'Owner'),'T22':('獨立審核（QA-005）',['T17'],'非作者 session'),
'T23':('早期六角色效能替身',['T03'],'')}
REQ={'T03':'device','T14':'device','T15':'device','T21':'device','T23':'device'}
seen=[]; left=dict(T); lv=0
def up(t,a=None):
    a=set() if a is None else a
    for d in T[t][1]:
        if d not in a: a.add(d); up(d,a)
    return a
while left:
    r=[t for t in left if all(d in seen for d in T[t][1])]; assert r,'cycle'
    print('wave',lv,' '.join(r)); seen+=r; [left.pop(t) for t in r]; lv+=1
A=lambda n,c:print(('PASS ' if c else 'FAIL ')+n)
for t in ('T03','T14','T15','T21','T23'): A(t+' has T19 (iOS install) upstream','T19' in up(t))
A('T15 dunk/layup replay after T12,T13',{'T12','T13'}<=up('T15')); A('T16 audio after T15','T15' in up('T16')); A('T21 owner test after touch T14','T14' in up('T21'))
A('T17 includes T06 and every G1 task',set(T)-{'T17','T18','T22'}<=up('T17')); A('T22 after T17','T17' in up('T22')); A('T18 not upstream of G1','T18' not in up('T22'))
k=sorted(T); print('| 依賴→ | '+' | '.join(x[1:] for x in k)+' |')
if __name__=='__main__':
    for t in k: print('| **%s** | '%t+' | '.join('●' if d in T[t][1] else ('○' if d in up(t) else ('—' if d==t else '')) for d in k)+' |')
