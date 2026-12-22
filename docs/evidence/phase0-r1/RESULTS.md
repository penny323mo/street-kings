# Phase 0 R1 — 離線驗算結果

日期 2026-12-22｜執行：Claude Opus 5.6，macOS，Python 3.9 標準程式庫，沒有安裝任何套件。
**性質：** 規劃用獨立模型，不是遊戲程式、不是 Godot 或真機測試、不是 benchmark。

## 重現
```sh
cd docs/evidence/phase0-r1/calc
python3 cases.py            # 其餘輕量腳本同樣直接執行
python3 shots.py            # 約 1.5 分鐘，8 個 process
python3 calibrate.py        # 約 1 分鐘
python3 matrix.py           # 約 3.5 分鐘，45 格 × 20,000
cd ../gen && python3 gen.py # 重新產生 docs/02 及 docs/15
```
Seed 寫在各腳本內；同一 Python 版本輸出應相同。

## 演算法與假設
- 自由飛行為解析拋物線；碰撞為 signed distance＋conservative advancement；沒有空氣阻力、旋轉、摩擦、連接座、支柱、籃網、球員。
- 框 torus 中心線 0.234 m、管 0.009 m；球 0.1155 m；e_框 0.55、e_板 0.65，法向速度 < 0.25 m/s 時為 0。
- 投籃誤差：縱深 N(μ, σ)、左右 N(0, 0.6σ)，截斷 2.5σ；出手高 2.3 m；最低速度角＋4°。
- 近框 2 cm 以外的投籃以解析判定略過碰撞；加入前後 `shots.py` 的全部命中率逐字相同。

## 過程中發現及修正的模型問題
1. 初版在 4,000 條隨機軌跡中有 22 條出現最大 0.82 mm 漂移（持續貼框）。沒有放寬 0.1 mm 門檻；改為貼面滑動及位置投影後，最大 8.5e-06 m。
2. 初版「碰板後碰框」案例其實沒有碰板；已更換案例，現時驗證兩個接觸均發生。
3. AI 場景腳本初版有一行無條件印 PASS；已改為由檢查結果決定。
4. 校準腳本初版 σ 過大，令瞄準點落到射手後方而出錯；1.5 m 的 σ 上限改為 0.55。

## 輸出
### 碰撞及計分案例（`cases.py`）
```text
geometry: inner radius 0.2250, max non-overlap centre offset 0.1095
v0.1 geometry really gives inner radius 0.2160, max offset 0.1005
PASS zero-error close 2 v=4.92 T=0.66 touch=[]
PASS zero-error mid 2 v=7.33 T=1.06 touch=[]
PASS zero-error long 2 v=8.21 T=1.20 touch=[]
PASS zero-error three v=8.73 T=1.29 touch=[]
PASS zero-error deep three v=9.33 T=1.38 touch=[]
PASS zero-error layup front v=3.73 T=0.56 touch=[]
PASS zero-error layup close v=3.27 T=0.50 touch=[]
PASS clean bank shot exists and scores aim depth +0.525
  dunk offset 0.0000: radial clearance +0.1095 m -> clean; free drop pen 0.0e+00 touched []
  dunk offset 0.0500: radial clearance +0.0595 m -> clean; free drop pen 0.0e+00 touched []
  dunk offset 0.0800: radial clearance +0.0295 m -> clean; free drop pen 0.0e+00 touched []
  dunk offset 0.1000: radial clearance +0.0095 m -> clean; free drop pen 0.0e+00 touched []
  dunk offset 0.1095: radial clearance +0.0000 m -> clean; free drop pen 0.0e+00 touched ['rim']
  dunk offset 0.1200: radial clearance -0.0105 m -> OVERLAP; free drop pen 0.0e+00 touched ['rim']
  dunk drift: offset 0.080 + 0.5 m/s x 0.050 s = 0.1049 (limit 0.1095)
  dunk drift: offset 0.080 + 0.5 m/s x 0.036 s = 0.0978 (limit 0.1095)
  dunk drift: offset 0.120 + 0.0 m/s x 0.042 s = 0.1200 (limit 0.1095)
PASS from below through hoop, falls back: no score 
PASS from below, never over tube: no score 
PASS direct rim hit 12.6 m/s 60 Hz CA pen=0.0e+00
     discrete same case: max penetration 29.4 mm, touched ['rim']
PASS direct rim hit 12.6 m/s 240 Hz CA pen=0.0e+00
     discrete same case: max penetration 29.4 mm, touched ['rim']
PASS direct rim hit 25.0 m/s 60 Hz CA pen=0.0e+00
     discrete same case: max penetration 24.5 mm, touched ['rim']
PASS direct rim hit 25.0 m/s 240 Hz CA pen=0.0e+00
     discrete same case: max penetration 24.5 mm, touched ['rim']
PASS direct rim hit 40.0 m/s 60 Hz CA pen=0.0e+00
     discrete same case: max penetration 0.0 mm, touched []
PASS direct rim hit 40.0 m/s 240 Hz CA pen=0.0e+00
     discrete same case: max penetration 23.2 mm, touched ['rim']
  back gap board-to-tube-centre 0.141 m
PASS drop into board+rim wedge touch=['board', 'rim'] pen=1.9e-06 t=0.68
PASS board first, then rim touch=['board', 'rim']
PASS 4000 random near-rim trajectories up to 25 m/s max pen 8.5e-06 m, illegal crossings 0
PASS 2000 legal dunk releases (offset<=0.08, vh<=0.4, vz 5-7): clean score 2000
PASS shot value 2/3 by take-off feet [((0, 6.74), 2), ((0, 6.76), 3), ((-6.3, 0.3), 2), ((-6.9, 0.3), 3), ((-5.2, 4.6), 3), ((0, 1.0), 2), ((6.75, 0), 3), ((6.6, 0.5), 2)]
ALL PASS
```

### σ 與命中率、框半徑對照（`shots.py`）
```text
seeds 101-104, 5,000 each; same normals for every cell; SE at p=.65 is 0.34 pp
v01  d=6.75 sigma=0.090 Rc=0.225 make=65.155% maxpen=0.0e+00
v01  d=6.75 sigma=0.090 Rc=0.234 make=70.380% maxpen=0.0e+00
ca   d=6.75 sigma=0.090 Rc=0.225 make=67.035% maxpen=1.3e-05
ca   d=6.75 sigma=0.090 Rc=0.234 make=72.075% maxpen=4.2e-06
sigma   0.030  0.045  0.060  0.075  0.090  0.105  0.120  0.140  0.160  0.200  0.250  0.320
d=4.60   99.0   93.8   86.6   79.2   71.5   63.7   56.2   47.7   39.9   29.3   21.5   15.9
d=6.75   99.1   93.8   87.0   79.7   72.1   64.0   56.3   47.7   39.9   29.0   21.2   15.7
max penetration 5.1e-05 m
```

### 45 格：設計目標／v0.1 公式／差距（`matrix.py`）
```text
cell                         1.5 m             4.6 m             6.0 m             6.9 m             8.0 m   (target / v0.1 formula / gap pp)
c=0.0 perfect     96/ 98.9/ +2.9   82/ 97.0/+15.0   78/ 96.1/+18.1   72/ 93.2/+21.2   60/ 94.6/+34.6
c=0.0 good        86/ 92.8/ +6.8   62/ 79.3/+17.3   56/ 76.2/+20.2   48/ 73.2/+25.2   38/ 70.4/+32.4
c=0.0 other       62/ 83.9/+21.9   36/ 67.1/+31.1   31/ 62.9/+31.9   26/ 59.8/+33.8   18/ 56.2/+38.2
c=0.4 perfect     86/ 97.3/+11.3   66/ 90.5/+24.5   61/ 88.7/+27.7   55/ 85.3/+30.3   43/ 85.3/+42.3
c=0.4 good        68/ 80.1/+12.1   46/ 63.4/+17.4   40/ 58.7/+18.7   34/ 55.8/+21.8   25/ 51.2/+26.2
c=0.4 other       45/ 68.3/+23.3   24/ 49.9/+25.9   20/ 45.0/+25.0   17/ 42.1/+25.1   11/ 38.1/+27.1
c=0.8 perfect     72/ 94.7/+22.7   50/ 83.4/+33.4   45/ 80.7/+35.7   40/ 77.5/+37.5   29/ 75.2/+46.2
c=0.8 good        50/ 68.0/+18.0   32/ 49.4/+17.4   27/ 44.3/+17.3   23/ 41.3/+18.3   16/ 37.4/+21.4
c=0.8 other       30/ 55.1/+25.1   14/ 36.4/+22.4   12/ 32.1/+20.1   10/ 29.8/+19.8    6/ 26.9/+20.9
cells outside +-2 pp: 45 of 45
P-4 check at 6.9 m: r50 perfect 90.6 vs r85 good 77.4
```

### 目標可行性擬合（`calibrate.py`）
```text
d=1.50 0.020:99.8 0.040:98.3 0.060:96.2 0.080:90.7 0.100:82.4 0.125:71.7 0.150:61.4 0.180:51.2 0.220:43.9 0.280:33.6 0.360:26.9 0.450:19.7 0.550:15.3
d=6.75 0.020:100.0 0.040:96.2 0.060:87.2 0.080:77.1 0.100:66.2 0.125:53.6 0.150:43.2 0.180:33.6 0.220:25.6 0.280:19.0 0.360:14.5 0.450:10.8 0.550:8.8
fitted: sigma(4.6 m, good, open)=0.103 D ['0.90', '1.00', '1.12', '1.27', '1.62'] T {'perfect': '0.67', 'good': '1.00', 'other': '1.74'} C {0.0: '1.00', 0.4: '1.40', 0.8: '1.95'}
c=0.0 perfect   -0.4  +0.5  +0.6  +1.0  +0.3
c=0.0 good      -0.6  +2.8  +2.4  +3.2  -0.1
c=0.0 other     -4.5  -1.9  -1.5  -1.2  +0.5
c=0.4 perfect   +1.9  +2.3  +1.3  +0.1  -1.5
c=0.4 good      +1.9  -0.2  -0.3  -0.8  -0.8
c=0.4 other     -2.1  -1.8  -0.9  -0.2  +1.6
c=0.8 perfect   +1.5  -0.2  -1.6  -3.3  -2.7
c=0.8 good      +1.2  -2.5  -1.8  -1.3  +0.4
c=0.8 other     +0.6  +1.1  +1.2  +1.1  +2.8
cells within 2 pp: 35 of 45; worst 4.5 pp; floor of make% at sigma 0.55: 8.8
```

### 運球時間（`dribble.py`）
```text
COR 0.76 [('h=0.55', '23.11 ticks', 'push 2.58 m/s'), ('h=0.75', '28.53 ticks', 'push 3.09 m/s'), ('h=0.95', '33.15 ticks', 'push 3.52 m/s')]
COR 0.78 [('h=0.55', '23.43 ticks', 'push 2.43 m/s'), ('h=0.75', '28.93 ticks', 'push 2.90 m/s'), ('h=0.95', '33.61 ticks', 'push 3.31 m/s')]
v0.1 slot: 4+8+4=16 ticks; at 0.88 playback = 18.2 ticks
  h=0.55 fits 16.0 ticks only if caught at 2.0 m/s upward, pushed at 3.5 m/s
  h=0.55 fits 18.2 ticks only if caught at 1.5 m/s upward, pushed at 3.0 m/s
  h=0.55 fits 20.0 ticks only if caught at 1.1 m/s upward, pushed at 2.7 m/s
  h=0.75 fits 16.0 ticks only if caught at 3.3 m/s upward, pushed at 5.1 m/s
  h=0.75 fits 18.2 ticks only if caught at 2.7 m/s upward, pushed at 4.5 m/s
  h=0.75 fits 20.0 ticks only if caught at 2.2 m/s upward, pushed at 4.0 m/s
  h=0.95 fits 16.0 ticks only if caught at 4.7 m/s upward, pushed at 6.8 m/s
  h=0.95 fits 18.2 ticks only if caught at 3.9 m/s upward, pushed at 6.0 m/s
  h=0.95 fits 20.0 ticks only if caught at 3.3 m/s upward, pushed at 5.4 m/s
proposed crossover release/catch heights (COR .78, catch 1.0 m/s):
  hand change  air 22.6 ticks push 2.83
  crossover    air 20.6 ticks push 2.67
  behind back  air 24.8 ticks push 3.00
  high walk    air 30.7 ticks push 3.49
sprint pelvis travel per tick at 7.0 m/s: 11.7 cm
```

### Frame pacing 合成序列（`pacing.py`）
```text
stable 60                            {'old33_per_min': 0.0, 'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'p95': 1, 'p99': 1, 'stall': 0, 'suspended': 0}
stable 30                            {'old33_per_min': 1647.8, 'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
60 with 1 drop/min                   {'old33_per_min': 1.0, 'late_per_min': 1.0, 'hitch_ms_s': 0.28, 'p95': 1, 'p99': 1, 'stall': 0, 'suspended': 0}
60 with 40 drops/min                 {'old33_per_min': 39.6, 'late_per_min': 39.56, 'hitch_ms_s': 10.99, 'p95': 1, 'p99': 2, 'stall': 0, 'suspended': 0}
30 with 3 late/min                   {'old33_per_min': 1646.5, 'late_per_min': 3.0, 'hitch_ms_s': 0.83, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
30 with 400 ms stall                 {'old33_per_min': 1638.8, 'late_per_min': 0.99, 'hitch_ms_s': 6.07, 'p95': 2, 'p99': 2, 'stall': 1, 'suspended': 0}
30, 20 s background (event logged)   {'old33_per_min': 1648.7, 'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 1}
30, 20 s gap, NO lifecycle event     {'old33_per_min': 1237.2, 'late_per_min': 0.75, 'hitch_ms_s': 249.67, 'p95': 2, 'p99': 2, 'stall': 1, 'suspended': 0}
uneven 20/40 "30fps"                 {'old33_per_min': 900.0, 'late_per_min': 900.0, 'hitch_ms_s': 250.0, 'p95': 3, 'p99': 3, 'stall': 0, 'suspended': 0}
stable 60 on 120 Hz                  {'old33_per_min': 0.0, 'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
stable 30, 1 ms clock                {'old33_per_min': 1647.8, 'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
```

### 輸入時間戳（`timing.py`）
```text
receipt       30 FPS: misjudged 33.5%, P95 err 31.7 ms | 60 FPS: misjudged 16.7%, P95 err 15.8 ms | 120 FPS: misjudged  8.3%, P95 err  7.9 ms |
receipt-half  30 FPS: misjudged 17.0%, P95 err 15.8 ms | 60 FPS: misjudged  8.5%, P95 err  7.9 ms | 120 FPS: misjudged  4.2%, P95 err  4.0 ms |
stamp +-1ms   30 FPS: misjudged  1.1%, P95 err  1.0 ms | 60 FPS: misjudged  1.1%, P95 err  1.0 ms | 120 FPS: misjudged  1.1%, P95 err  1.0 ms |
stamp exact   30 FPS: misjudged  0.0%, P95 err  0.0 ms | 60 FPS: misjudged  0.0%, P95 err  0.0 ms | 120 FPS: misjudged  0.0%, P95 err  0.0 ms |
```

### 射失落點（`rebound.py`）
```text
flight to hoop centre 1.28 s; misses with contact 1767 of 3000
x P10/50/90: -2.10 1.09 3.12
z P10/50/90: -0.16 1.09 2.05
t P10/50/90: 1.59 2.06 2.30
right-side (x>0) share 0.62
example x=3.45 z=1.08 t=2.03 z1=0.67 z2=-2.29 ['board', 'rim']
example x=1.84 z=1.90 t=2.13 z1=-0.14 z2=-2.26 ['board', 'rim']
example x=2.94 z=1.23 t=2.07 z1=-0.74 z2=0.15 ['board', 'rim']
example x=2.75 z=1.17 t=2.33 z1=2.03 z2=0.02 ['board', 'rim']
example x=2.88 z=1.06 t=2.33 z1=2.02 z2=-0.22 ['board', 'rim']
example x=3.01 z=1.94 t=1.97 z1=-0.62 z2=2.47 ['rim']
```

### AI 場景（`ai_scenarios.py`）
```text
v0.1 scenario 1: |UA| at 1.3 s = 7.666 m but d2 legs sum 6.7 m; A leg 0.9-1.3 s needs 11.1 m/s; (-6.3,0.3) is three? False
v0.1 scenario 3 L4 +-20% floor 192 ms, L5 floor 160 ms
--- S1 drive, help, corner
PASS S1 all legs within speed/acceleration caps 
1.6 s: |UA|=7.81 d2-U=1.24 d2-A=7.13
PASS S1 triangle inequality 
PASS S1 A is behind the arc 
PASS S1 A set before the ball arrives pass 8.27 m at 11 m/s = 0.75 s, arrives 2.45
PASS S1 lane open: d2 cannot reach the lane in time lane offset 1.00 m, ball passes after 0.06 s
PASS S1 closeout late: gap at A release > 1.8 m (c=0) gap 3.47 m at 2.95 s
EP layup 0.99 | pass A 1.36 | pass B 1.05
PASS S1 best = pass to A 
--- S2 ball screen, switch, post lob
PASS S2 all legs within speed/acceleration caps 
PASS S2 screen legal: 12 ticks set before contact 
lob 4.53 m, T=0.90 s, apex 3.36 m, passes nearest d3 (0.28 m off) at height 2.89 m; v0.1 table allowed 0.6 s
PASS S2 lob clears d3 standing reach 2.75 m 
PASS S2 d2 cannot intercept at the catch needs 2.77 m, covers 2.50 m
A left open, B->A kick-out 7.74 m = 0.70 s
EP U iso 0.99 | B post via lob 1.01 | A corner now 0.39 (d2 still attached)
--- S3 miss, rebound (landing from rebound.py: x=1.84 z=1.90 t=2.13 at 2.6 m)
PASS S3 all legs within speed/acceleration caps 
PASS S3 B within 0.95 m reach of ball 0.17 m
PASS S3 d3 within 0.95 m reach of ball 0.19 m
  d1 to loose ball 0.45 m -> earliest 0.51 s
  U to loose ball 4.02 m -> earliest 1.22 s
  d2 to loose ball 3.42 m -> earliest 1.14 s
  A to loose ball 5.24 m -> earliest 1.37 s
PASS S3 first information about the bounce is after rim contact 
ALL PASS
```

### Build identity（`build_identity.py`）
```text
PASS same SHA, clock embedded: payload really differs
PASS   v0.1 path /b/<sha>/ would collide
PASS   digest paths do not collide
PASS same SHA, commit-epoch only: identical digest, safe to reuse
PASS mixed build rejected
PASS partial upload rejected
PASS rollback = pointer change only, old files intact
PASS edited manifest rejected
```

### P1 工時（`effort.py`）
```text
owner hands-on + review from task table: 30.5-44.5 h
optimistic   ops/review 30 + owner share of cleanup 10 (of 33) + rework 6 = 46 h = 5.8 weeks at 8 h
normal       ops/review 38 + owner share of cleanup 33 (of 66) + rework 21 = 92 h = 11.5 weeks at 8 h
conservative ops/review 44 + owner share of cleanup 110 (of 110) + rework 77 = 232 h = 29.0 weeks at 8 h
agent active output: 24 tasks x 30k-100k tokens x 7.25 s/1k = 1.4-4.8 h
optimistic   MVP: new P1 + v0.1 P2-P5 = 236 h (30 wk); plus un-budgeted cleanup of the other MVP clips up to 22 h -> 258 h (32 wk)
normal       MVP: new P1 + v0.1 P2-P5 = 427 h (53 wk); plus un-budgeted cleanup of the other MVP clips up to 90 h -> 517 h (65 wk)
conservative MVP: new P1 + v0.1 P2-P5 = 822 h (103 wk); plus un-budgeted cleanup of the other MVP clips up to 365 h -> 1187 h (148 wk)
```

### P1 依賴（`tasks.py`）
```text
wave 0 T00
wave 1 T01
wave 2 T02 T04 T05 T19
wave 3 T03 T06 T07 T08
wave 4 T09 T23
wave 5 T10 T11 T20
wave 6 T12 T13 T14
wave 7 T15 T21
wave 8 T16
wave 9 T17 T18
wave 10 T22
PASS T03 has T19 (iOS install) upstream
PASS T14 has T19 (iOS install) upstream
PASS T15 has T19 (iOS install) upstream
PASS T21 has T19 (iOS install) upstream
PASS T23 has T19 (iOS install) upstream
PASS T15 dunk/layup replay after T12,T13
PASS T16 audio after T15
PASS T21 owner test after touch T14
PASS T17 includes T06 and every G1 task
PASS T22 after T17
PASS T18 not upstream of G1
| 依賴→ | 00 | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 |
| **T00** | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T01** | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T02** | ○ | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T03** | ○ | ○ | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | ● |  |  |  |  |
| **T04** | ○ | ● |  |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T05** | ○ | ● |  |  |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T06** | ○ | ○ |  |  |  | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T07** | ○ | ○ |  |  |  | ● |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T08** | ○ | ○ | ● |  | ● |  |  |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T09** | ○ | ○ | ○ | ● | ○ |  |  |  | ● | — |  |  |  |  |  |  |  |  |  | ○ |  |  |  |  |
| **T10** | ○ | ○ | ○ | ○ | ○ | ○ |  | ● | ○ | ● | — |  |  |  |  |  |  |  |  | ○ |  |  |  |  |
| **T11** | ○ | ○ | ○ | ○ | ○ | ○ |  | ● | ○ | ● |  | — |  |  |  |  |  |  |  | ○ |  |  |  |  |
| **T12** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ● | ● | — |  |  |  |  |  |  | ○ |  |  |  |  |
| **T13** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ● | ● |  | — |  |  |  |  |  | ○ |  |  |  |  |
| **T14** | ○ | ○ | ○ | ● | ○ | ○ |  | ○ | ○ | ○ | ● | ● |  |  | — |  |  |  |  | ○ |  |  |  |  |
| **T15** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ○ | ● | ● | ● | — |  |  |  | ○ |  |  |  | ● |
| **T16** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● | ● | — |  |  | ○ |  |  |  | ○ |
| **T17** | ○ | ○ | ○ | ○ | ○ | ○ | ● | ○ | ○ | ○ | ○ | ○ | ● | ● | ○ | ● | ● | — |  | ○ | ● | ● |  | ○ |
| **T18** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● |  | — | ○ |  |  |  | ○ |
| **T19** | ○ | ● |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | — |  |  |  |  |
| **T20** | ○ | ○ | ○ | ○ | ○ | ○ |  | ● | ○ | ● |  |  |  |  |  |  |  |  |  | ○ | — |  |  |  |
| **T21** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ● |  |  | ● |  |  |  |  | ○ |  | — |  |  |
| **T22** | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● |  | ○ | ○ | ○ | — | ○ |
| **T23** | ○ | ○ | ○ | ● |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | ○ |  |  |  | — |
```

