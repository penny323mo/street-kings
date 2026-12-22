"""R2-I2. Reference model of early presses while the dribble is in the air. Test-design oracle for P1-T10, not game code.
BUFFER  : 8-tick early press before a BODY window opens. Unused -> EXPIRED.
QUEUE   : one slot, for an action that needs the ball while the player's own dribble is airborne. Bound to possession_id and that catch;
          it has no 8-tick limit, it ends at the catch (or its +2 tick window).
REJECTED: can never become legal in this possession state. Every press gets exactly one immediate answer and one final outcome."""
import sys; sys.dont_write_bytecode=True
BUF=8; WIN=2; PRI=('SHOOT','PASS','SKILL'); NEED={'SHOOT','PASS','SKILL'}
def run(ev,release=4,catch=27,mut=''):
    """ev: (tick, kind). kinds: PRESS_x, RELEASE_SHOOT, STEAL, BUMP (dribble lost), LATE_CATCH (hand arrives +2), CUT / STOP (feet only)"""
    log=[]; slot=None; owner=True; late=0; held=False; E=sorted(ev,key=lambda e:e[0])
    for t in range(0,catch+WIN+BUF+3):
        now=[k for a,k in E if a==t]
        if 'STEAL' in now or 'BUMP' in now:                                # loss of the ball beats every input of the same tick
            owner=False
            if slot and mut!='keep-after-steal': log.append((t,slot[0],'CLEARED_LOST_BALL')); slot=None
        if 'LATE_CATCH' in now: late=WIN
        if 'CUT' in now or 'STOP' in now: log.append((t,'FEET','NOW'))        # movement never waits for the ball
        P=sorted((k[6:] for k in now if k.startswith('PRESS_')),key=PRI.index)
        for i,x in enumerate(P):
            if i: log.append((t,x,'REJECTED_SAME_TICK')); continue
            if x=='SHOOT': held=True
            if not owner: log.append((t,x,'REJECTED_NO_BALL')); continue
            if release<t<catch+late:
                if slot: log.append((t,slot[0],'REPLACED'))
                slot=(x,t); log.append((t,x,'QUEUED'))
            else: log.append((t,x,'STARTED'))
        if 'RELEASE_SHOOT' in now:
            held=False
            if slot and slot[0]=='SHOOT': log.append((t,'SHOOT','CANCELLED_BY_RELEASE')); slot=None
        if slot and mut=='expire-8' and t-slot[1]>BUF: log.append((t,slot[0],'EXPIRED')); slot=None
        if slot and owner and t==catch+late: log.append((t,slot[0],'STARTED')); slot=None
        if slot and not owner and t==catch+late: log.append((t,slot[0],'STARTED')); slot=None
    if slot: log.append((99,slot[0],'STUCK'))
    return log
C=[('shoot at tick 5, held: starts at the catch, tick 27',[(5,'PRESS_SHOOT')],[(5,'SHOOT','QUEUED'),(27,'SHOOT','STARTED')]),
('shoot at tick 5, let go at 15: withdrawn, never a surprise shot',[(5,'PRESS_SHOOT'),(15,'RELEASE_SHOOT')],[(5,'SHOOT','QUEUED'),(15,'SHOOT','CANCELLED_BY_RELEASE')]),
('shoot then pass: last press wins',[(5,'PRESS_SHOOT'),(12,'PRESS_PASS')],[(5,'SHOOT','QUEUED'),(12,'SHOOT','REPLACED'),(12,'PASS','QUEUED'),(27,'PASS','STARTED')]),
('shoot and pass in the same tick: shoot wins, pass is told so',[(9,'PRESS_PASS'),(9,'PRESS_SHOOT')],[(9,'SHOOT','QUEUED'),(9,'PASS','REJECTED_SAME_TICK'),(27,'SHOOT','STARTED')]),
('stolen at 18: queue cleared, nothing fires later',[(5,'PRESS_SHOOT'),(18,'STEAL')],[(5,'SHOOT','QUEUED'),(18,'SHOOT','CLEARED_LOST_BALL')]),
('steal and press in the same tick: no ball',[(18,'STEAL'),(18,'PRESS_PASS')],[(18,'PASS','REJECTED_NO_BALL')]),
('hard stop and cut while queued: feet now, shot at the catch',[(5,'PRESS_SHOOT'),(8,'CUT'),(20,'STOP')],[(5,'SHOOT','QUEUED'),(8,'FEET','NOW'),(20,'FEET','NOW'),(27,'SHOOT','STARTED')]),
('late catch +2: queue waits for the real catch',[(5,'PRESS_SHOOT'),(26,'LATE_CATCH')],[(5,'SHOOT','QUEUED'),(29,'SHOOT','STARTED')]),
('press before the ball leaves the hand: immediate',[(3,'PRESS_PASS')],[(3,'PASS','STARTED')]),
('press on the catch tick: immediate',[(27,'PRESS_SHOOT')],[(27,'SHOOT','STARTED')])]
def test(m=''): return [n for n,e,w in C if run(e,mut=m)!=w]
if __name__=='__main__':
    b=test(); ok=not b
    for n,e,w in C: print(('FAIL ' if n in b else 'PASS ')+n,run(e))
    for m,why in (('expire-8','the 8-tick buffer also applied to the airborne ball (R1 text): shot at tick 5 is lost'),('keep-after-steal','queue survives a steal')): q=test(m); ok&=bool(q); print(('PASS ' if q else 'FAIL ')+'mutant rejected: '+why,'(%d cases)'%len(q))
    w,h=844,390; safe=47; left=.275*w-safe; right=left; print('touch zones on 844x390 pt: old stick zone 0-40%% overlapped the central band (27.5-72.5%%) by 12.5%% = %.0f pt; new spawn zone %.0f-%.0f pt = %.0f pt usable; right zone needs 56+10+72 = 138 pt of %.0f'%(.125*w,safe,.275*w,left,right)); ok&=right>=138
    print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
