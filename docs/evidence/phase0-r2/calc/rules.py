"""R2-B2. Reference reducer for shot / block / clock rules (docs/07 sec.4), with fixed cases, order permutations and planted mutants.
Planning oracle for P1-T07 test design, not game code."""
import sys; sys.dont_write_bytecode=True
import itertools
from geom import *
PRI=['GAME_CLOCK','SHOT_CLOCK','RELEASE','CROSSING','GOALTEND','BLOCK','DUNK_BLOCKED','STEAL','RIM','BOARD','CATCH','FLOOR','OOB','WATCHDOG']
def order(ev,tie=1e-6):
    ev=sorted(ev,key=lambda e:(e[0],PRI.index(e[1]))); out=[]; g=[]
    for e in ev:
        if g and e[0]-g[0][0]>tie: out+=sorted(g,key=lambda e:PRI.index(e[1])); g=[]
        g.append(e)
    return out+sorted(g,key=lambda e:PRI.index(e[1]))
def run(ev,start='HELD',value=2,mut='',substep=1/240):
    st=start; shot=None; rim=False; sc=gc=False; pts=0; end=None; tr=[st]; t_block=None
    def go(x):
        nonlocal st; st=x; tr.append(x)
    def lost():            # the shot is over without a score
        nonlocal shot,end
        shot=None
        if gc: end='END'
        elif sc: end='VIOLATION'
    for t,k in order(ev) if mut!='no-order' else ev:
        if end: break
        if st=='BLOCKED' and t>=t_block+substep-1e-12: go('LOOSE')
        air=shot is not None
        if k=='GAME_CLOCK':
            if air: gc=True
            else: end='END'
        elif k=='SHOT_CLOCK':
            if rim: continue                                   # rim contact already stopped the shot clock
            if air and mut!='r1-expiry': sc=True
            else: end='VIOLATION'; shot=None
        elif k=='RELEASE' and st=='HELD': shot=value; rim=False; go('SHOOTING')
        elif k in('RIM','BOARD') and st in('SHOOTING','REBOUNDING','LOOSE'):
            if k=='RIM' or mut=='board-resets': rim=True; sc=False
            if mut=='rim-ends-buzzer' and gc: shot=None; end='END'
            if st=='SHOOTING': go('REBOUNDING')
        elif k=='CROSSING' and st in('SHOOTING','REBOUNDING','LOOSE'):
            pts+=(shot if air else 2) if mut!='always2' else 2; go('SCORING'); go('DEAD_BALL'); end='SCORE'
        elif k=='GOALTEND' and st=='SHOOTING' and not rim: pts+=shot; go('DEAD_BALL'); end='SCORE'
        elif k=='BLOCK' and st=='SHOOTING' and not rim:
            if mut=='block-loose': go('LOOSE')
            else: go('BLOCKED')
            t_block=t; lost()
        elif k=='DUNK_BLOCKED' and st=='HELD': go('LOOSE')
        elif k=='CATCH' and st in('SHOOTING','REBOUNDING','LOOSE'):
            lost()
            if not end: rim=False; go('HELD')
        elif k=='FLOOR' and st in('SHOOTING','REBOUNDING','LOOSE'):
            lost()
            if not end and st!='LOOSE': go('LOOSE')
        elif k=='OOB' and st!='DEAD_BALL': lost(); go('DEAD_BALL'); end=end or 'OOB'
        elif k=='WATCHDOG' and (sc or gc): end='ERR_PENDING_SHOT'; shot=None
    if st=='BLOCKED' and not end: go('LOOSE')
    return end or 'PLAY',pts,'>'.join(tr)
def flight(d,x,y,h=2.3,extra=4):
    v,_,_=launch(d,h,extra,x,y); r=fly((-d,0,h),v,R_FIX); ev=[(0.0,'RELEASE')]
    for e in r['log']:
        if e[0] in('rim','board'): ev.append((e[1],e[0].upper()))
        if e[0]=='DOWN' and r['score']: ev.append((e[1],'CROSSING'))
    if not r['score']: ev.append((r['t']+.35,'FLOOR'))
    return ev
S2,S3=flight(4.6,0,0),flight(6.9,0,0); BANK=next(f for f in (flight(3.0,.30+i*.005,0,extra=6) for i in range(160)) if [k for _,k in f]==['RELEASE','BOARD','CROSSING'])
RIMIN=next(f for f in (flight(6.75,-.05-i*.003,0) for i in range(60)) if 'RIM' in [k for _,k in f] and f[-1][1]=='CROSSING'); AIR=flight(6.75,-.6,.1)
assert [k for _,k in S2]==[k for _,k in S3]==['RELEASE','CROSSING'] and [k for _,k in AIR]==['RELEASE','FLOOR']
SC,GC=(.2,'SHOT_CLOCK'),(.2,'GAME_CLOCK'); t0=S3[-1][0]
CASES=[ # name, events, value, start, expected (result, points, state path or None)
('released, shot clock expires, clean swish 2',S2+[SC],2,'HELD',('SCORE',2,None)),
('released, shot clock expires, clean swish 3',S3+[SC],3,'HELD',('SCORE',3,None)),
('... rim then in',RIMIN+[SC],3,'HELD',('SCORE',3,None)),
('... board only, then in',BANK+[SC],2,'HELD',('SCORE',2,None)),
('... airball: violation when it lands, not at the horn',AIR+[SC],3,'HELD',('VIOLATION',0,None)),
('... rim, no score, rebound: play on',[(0,'RELEASE'),SC,(1.,'RIM'),(1.6,'CATCH')],3,'HELD',('PLAY',0,'HELD>SHOOTING>REBOUNDING>HELD')),
('... board only, no rim, caught: violation',[(0,'RELEASE'),SC,(1.,'BOARD'),(1.4,'CATCH')],2,'HELD',('VIOLATION',0,None)),
('... blocked after the horn: violation',[(0,'RELEASE'),SC,(.25,'BLOCK')],2,'HELD',('VIOLATION',0,'HELD>SHOOTING>BLOCKED')),
('... goaltended after the horn: counts',[(0,'RELEASE'),SC,(.8,'GOALTEND')],3,'HELD',('SCORE',3,None)),
('game clock expires in flight, swish',S3+[GC],3,'HELD',('SCORE',3,None)),
('game clock expires in flight, rim, then in',RIMIN+[GC],3,'HELD',('SCORE',3,None)),
('game clock expires in flight, airball',AIR+[GC],3,'HELD',('END',0,None)),
('both clocks expire in flight, swish',S3+[SC,GC],3,'HELD',('SCORE',3,None)),
('both clocks expire in flight, rim then in',RIMIN+[SC,GC],3,'HELD',('SCORE',3,None)),
('both clocks expire in flight, airball: end, no violation',AIR+[SC,GC],3,'HELD',('END',0,None)),
('both clocks expire with ball in hand',[SC,GC],2,'HELD',('END',0,None)),
('shot clock expires after rim contact: ignored',[(0,'RELEASE'),(1.,'RIM'),(1.1,'SHOT_CLOCK'),(1.5,'CATCH')],2,'HELD',('PLAY',0,None)),
('same TOI: release and shot clock -> too late',[(.2,'RELEASE'),SC],2,'HELD',('VIOLATION',0,'HELD')),
('same TOI: release and game clock -> too late',[(.2,'RELEASE'),GC],2,'HELD',('END',0,'HELD')),
('release 2 us before the clock: in time',[(.199998,'RELEASE'),SC,(1.2,'CROSSING')],2,'HELD',('SCORE',2,None)),
('same TOI: release and block',[(.2,'RELEASE'),(.2,'BLOCK')],2,'HELD',('PLAY',0,'HELD>SHOOTING>BLOCKED>LOOSE')),
('same TOI: release and dunk block',[(.2,'RELEASE'),(.2,'DUNK_BLOCKED')],2,'HELD',('PLAY',0,'HELD>SHOOTING')),
('dunk blocked in the hand',[(.2,'DUNK_BLOCKED')],2,'HELD',('PLAY',0,'HELD>LOOSE')),
('same TOI: goaltend and crossing: one score',[(0,'RELEASE'),(1.,'GOALTEND'),(1.,'CROSSING')],3,'HELD',('SCORE',3,None)),
('same TOI: block and crossing: score stands',[(0,'RELEASE'),(1.,'BLOCK'),(1.,'CROSSING')],3,'HELD',('SCORE',3,None)),
('same TOI: block and rim',[(0,'RELEASE'),(1.,'BLOCK'),(1.,'RIM')],3,'HELD',('PLAY',0,'HELD>SHOOTING>BLOCKED>LOOSE')),
('same TOI: clock, goaltend, block, crossing',[(0,'RELEASE'),(1.,'SHOT_CLOCK'),(1.,'GOALTEND'),(1.,'BLOCK'),(1.,'CROSSING')],3,'HELD',('SCORE',3,None)),
('block: BLOCKED first, LOOSE next substep, then catch',[(0,'RELEASE'),(.3,'BLOCK'),(.302,'CATCH'),(.32,'CATCH')],2,'HELD',('PLAY',0,'HELD>SHOOTING>BLOCKED>LOOSE>HELD')),
('blocked ball falls in: loose-ball 2',[(0,'RELEASE'),(.3,'BLOCK'),(1.,'CROSSING')],3,'HELD',('SCORE',2,None)),
('pending shot never resolves: watchdog, never silent',[(0,'RELEASE'),SC,(5.2,'WATCHDOG')],2,'HELD',('ERR_PENDING_SHOT',0,None))]
def test(mut=''):
    bad=[]
    for n,ev,v,s,w in CASES:
        for pe in (itertools.permutations(ev) if len(ev)<=5 else [ev]):       # result must not depend on arrival order
            r=run(list(pe),s,v,mut)
            if r[0]!=w[0] or r[1]!=w[1] or w[2] and r[2]!=w[2]: bad.append((n,r)); break
    return bad
if __name__=='__main__':
    b=dict((n,r) for n,r in test()); ok=not b
    for n,ev,v,s,w in CASES: print(('FAIL ' if n in b else 'PASS ')+n,b.get(n) or run(ev,s,v))
    for m,why in (('r1-expiry','R1 text: violation at the horn if the rim was not touched yet'),('board-resets','board counts as rim'),('rim-ends-buzzer','rim contact ends a buzzer shot'),('always2','every basket is 2'),('block-loose','BLOCK skips BLOCKED'),('no-order','no TOI ordering')):
        q=test(m); ok&=bool(q); print(('PASS ' if q else 'FAIL ')+'mutant rejected: '+why,'(%d cases)'%len(q))
    print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
