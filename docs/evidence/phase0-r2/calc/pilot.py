"""R2-I4. Six-clip pilot: split of the R1 per-clip estimate (1.5 / 3 / 5 h) and what automation could change. All numbers are ESTIMATES."""
import sys; sys.dont_write_bytecode=True
L=('optimistic','normal','conservative')
C={'automated run + reading its report':(.2,.3,.5),'human Blender cleanup':(.9,1.8,3.0),'visual review by Owner':(.2,.4,.6),'rework':(.2,.5,.9)}
tot=[round(sum(v[i] for v in C.values()),2) for i in range(3)]; ok=tot==[1.5,3.0,5.0]
print(('PASS ' if ok else 'FAIL ')+'split adds up to the R1 per-clip estimate',tot)
for n,v in C.items(): print('  %-38s per clip %s h | six clips %s h'%(n,'/'.join('%.1f'%x for x in v),'/'.join('%.1f'%(6*x) for x in v)))
print('script writing by the agent: 8 tools x 20k-60k tokens x 7.25 s/1k = %.0f-%.0f min, plus debugging on real clips (unknown)'%(8*20*7.25/60,8*60*7.25/60))
print('Owner hours for all 22 clips, by who does the cleanup and rework that automation leaves over')
print('  share automated    Owner does the rest          someone else does the rest (Owner reviews only)')
for a in (0,.3,.6): print('  %3d%%               %s h            %s h'%(100*a,' / '.join('%5.1f'%(22*(C['visual review by Owner'][i]+(1-a)*(C['human Blender cleanup'][i]+C['rework'][i]))) for i in range(3)),' / '.join('%5.1f'%(22*C['visual review by Owner'][i]) for i in range(3))))
print('the automated shares are sensitivity inputs, not predictions; the pilot measures them'); print('re-estimate after the pilot: remaining = sum over 16 clips of (measured median of its difficulty class) x (1 + measured rework rate); range = min..max of the class')
sys.exit(not ok)
