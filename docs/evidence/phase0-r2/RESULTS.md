# Phase 0 R2 — 離線驗算結果

日期 2026-12-22｜Claude Opus 5.6，macOS，Python 3.9 標準程式庫，沒有安裝套件。
**性質：** 規劃用獨立模型。不是遊戲程式、Godot 測試、真機量度或驗收成績。R1 證據原封保留於 [phase0-r1](../phase0-r1/RESULTS.md)。

## 重現
```sh
python3 docs/evidence/phase0-r2/calc/run_all.py        # 快速組，約 1–2 分鐘
python3 docs/evidence/phase0-r2/calc/run_all.py full   # 另加投籃分佈、矩陣、校準、驗證
python3 docs/evidence/phase0-r2/check_docs.py          # 文件、依賴、gate、秘密及大檔
python3 docs/evidence/phase0-r2/check_docs_mutants.py  # 在臨時副本植入 12 個文件缺陷
cd docs/evidence/phase0-r2/gen && python3 -B gen.py    # 重新產生 docs/02、docs/15
```
任何失敗均以非 0 exit code 結束；`run_all.py` 同時核對 exit code 及輸出文字。

## 三個頻率
`hz` 是規劃模型的 macro-step（投籃統計用 60 Hz）；正式 BallSolver 規格是 240 Hz substep；presentation 是 30／60／120 FPS。計分不可受任何一個影響。

## Seeds
投籃分佈 101–104；v0.1 矩陣 201–204；校準 301–304；頻率比較 501–508；乘積模型判定 701–720；獨立驗證 901–904。校準與驗證沒有共用 seed。

## 假設與限制
- 球 0.1155 m、torus 中心線 0.234 m、管 0.009 m；e_框 0.55、e_板 0.65；出手高 2.3 m；最低速度角＋4°；誤差截斷 2.5σ、左右 0.6σ。
- 沒有旋轉、摩擦、空氣阻力、連接座、支柱、籃網或球員。
- 投籃由離框 0.8 m 起逐步計算，之前為精確拋物線；離框、板 > 2 cm 的飛行用 shortcut，計分函式相同。
- Reviewer 提供的數字只用作事後對照，沒有寫入任何預期值。
- AI 場景檢查的是運動可行性，不是 AI 能力。工時全部是 ESTIMATE。

## 輸出
### R2-B1：第 309 球、頻率不變性、反例（`regress_scoring.py`）
```text
--- fixture: 6.75 m, sigma .09, seed 101, shot 309
z1=-0.784761177588306 z2=0.20585039396927673
R1 solver score at (60, 120, 240, 480) [0, 1, 1, 1]
R2 solver score at (60, 120, 240, 480) [1, 1, 1, 1]
PASS R1 defect still reproduces (0,1,1,1) 
PASS R2 counts it exactly once at every rate 
inward crossing t=0.10733173962614974 s, height above rim 0.16899750845379646 m
PASS crossing instant equals the closed-form root 
--- 4,000 random shots, identical input at four macro-step rates
rate-dependent shots: R1 33, R2 0 []
PASS R2 is rate independent (at most 1 in 1,000: chaotic edge contacts) 
PASS shortcut path agrees with full solver 
--- negative and boundary cases, every rate
PASS up through the hoop, straight back down [(0, ''), (0, ''), (0, ''), (0, '')]
PASS up through the hoop, over the rim, off the board, back in [(0, 'board'), (0, 'board'), (0, 'board'), (0, 'board')]
   R1 on the same input: [1, 1, 1, 1] | R2 events: ['UP', 'OUT', 'IN', 'DOWN']
PASS    the case is not vacuous (ball really re-enters and comes down inside) 
PASS    R1 wrongly counted it 
PASS from below, outside the net area [(0, ''), (0, ''), (0, ''), (0, '')]
PASS grazes outer rim, falls outside [(0, ''), (0, ''), (0, ''), (0, '')]
PASS flat line drive under the tube height [(0, 'rim'), (0, 'rim'), (0, 'rim'), (0, 'rim')]
PASS extreme 25 m/s downward through the centre [(1, ''), (1, ''), (1, ''), (1, '')]
PASS extreme 40 m/s into the rim [(0, 'rim'), (0, 'rim'), (0, 'rim'), (0, 'rim')]
PASS legal dunk release scores once, no latch repeat [(1, ''), (1, ''), (1, ''), (1, '')]
PASS dunk without a legal release event [(0, ''), (0, ''), (0, ''), (0, '')]
PASS arm height is still 0.12 m: 0.1201 arms, 0.1199 does not 
PASS two legal passes in one live ball: latched to 1 
PASS sliding chord path: 1,000 pieces = 1 piece, start +0.9 m 1
PASS sliding chord path: 1,000 pieces = 1 piece, start +0.3 m 0
ALL PASS
```

### 碰撞及計分案例（`cases.py`）
```text
geometry: inner radius 0.2250, max non-overlap centre offset 0.1095
v0.1 geometry really gives inner radius 0.2160, max offset 0.1005
PASS inner radius is 0.225 m and centre line is inner radius + tube 
PASS straight drop 0.108 m off centre: clean []
PASS straight drop 0.111 m off centre: must touch the rim ['rim']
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
  dunk drift: offset 0.080 + 0.4 m/s x 0.050 s = 0.0999 (limit 0.1095)
  dunk drift: offset 0.080 + 0.4 m/s x 0.036 s = 0.0942 (limit 0.1095)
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

### R2-B2：事件、pending shot、狀態（`rules.py`）
```text
PASS released, shot clock expires, clean swish 2 ('SCORE', 2, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS released, shot clock expires, clean swish 3 ('SCORE', 3, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS ... rim then in ('SCORE', 3, 'HELD>SHOOTING>REBOUNDING>SCORING>DEAD_BALL')
PASS ... board only, then in ('SCORE', 2, 'HELD>SHOOTING>REBOUNDING>SCORING>DEAD_BALL')
PASS ... airball: violation when it lands, not at the horn ('VIOLATION', 0, 'HELD>SHOOTING')
PASS ... rim, no score, rebound: play on ('PLAY', 0, 'HELD>SHOOTING>REBOUNDING>HELD')
PASS ... board only, no rim, caught: violation ('VIOLATION', 0, 'HELD>SHOOTING>REBOUNDING')
PASS ... blocked after the horn: violation ('VIOLATION', 0, 'HELD>SHOOTING>BLOCKED')
PASS ... goaltended after the horn: counts ('SCORE', 3, 'HELD>SHOOTING>DEAD_BALL')
PASS game clock expires in flight, swish ('SCORE', 3, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS game clock expires in flight, rim, then in ('SCORE', 3, 'HELD>SHOOTING>REBOUNDING>SCORING>DEAD_BALL')
PASS game clock expires in flight, airball ('END', 0, 'HELD>SHOOTING')
PASS both clocks expire in flight, swish ('SCORE', 3, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS both clocks expire in flight, rim then in ('SCORE', 3, 'HELD>SHOOTING>REBOUNDING>SCORING>DEAD_BALL')
PASS both clocks expire in flight, airball: end, no violation ('END', 0, 'HELD>SHOOTING')
PASS both clocks expire with ball in hand ('END', 0, 'HELD')
PASS shot clock expires after rim contact: ignored ('PLAY', 0, 'HELD>SHOOTING>REBOUNDING>HELD')
PASS same TOI: release and shot clock -> too late ('VIOLATION', 0, 'HELD')
PASS same TOI: release and game clock -> too late ('END', 0, 'HELD')
PASS release 2 us before the clock: in time ('SCORE', 2, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS same TOI: release and block ('PLAY', 0, 'HELD>SHOOTING>BLOCKED>LOOSE')
PASS same TOI: release and dunk block ('PLAY', 0, 'HELD>SHOOTING')
PASS dunk blocked in the hand ('PLAY', 0, 'HELD>LOOSE')
PASS same TOI: goaltend and crossing: one score ('SCORE', 3, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS same TOI: block and crossing: score stands ('SCORE', 3, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS same TOI: block and rim ('PLAY', 0, 'HELD>SHOOTING>BLOCKED>LOOSE')
PASS same TOI: clock, goaltend, block, crossing ('SCORE', 3, 'HELD>SHOOTING>SCORING>DEAD_BALL')
PASS block: BLOCKED first, LOOSE next substep, then catch ('PLAY', 0, 'HELD>SHOOTING>BLOCKED>LOOSE>HELD')
PASS blocked ball falls in: loose-ball 2 ('SCORE', 2, 'HELD>SHOOTING>BLOCKED>LOOSE>SCORING>DEAD_BALL')
PASS pending shot never resolves: watchdog, never silent ('ERR_PENDING_SHOT', 0, 'HELD>SHOOTING')
PASS mutant rejected: R1 text: violation at the horn if the rim was not touched yet (13 cases)
PASS mutant rejected: board counts as rim (1 cases)
PASS mutant rejected: rim contact ends a buzzer shot (2 cases)
PASS mutant rejected: every basket is 2 (9 cases)
PASS mutant rejected: BLOCK skips BLOCKED (4 cases)
PASS mutant rejected: no TOI ordering (29 cases)
ALL PASS
```

### R2-B3：AI 運動（`ai_scenarios.py`）
```text
caps: speed {'U': 6.6, 'A': 6.4, 'B': 5.8, 'd1': 6.6, 'd2': 6.4, 'd3': 5.8} | speeding up 9.0, braking 9.0 m/s2, vector sum the same
--- R1 failure fixtures
PASS rejected: S1 A to the corner, set at 1.95 ['1.60-1.95 s needs 0.8544 m, at most 0.5512 m']
PASS rejected: S2 B sprint to the screen, set at 1.6 ['0.20-1.60 s needs 4.8107 m, at most 4.3822 m']
PASS rejected: S2 U from standstill around the screen ['1.70-2.30 s needs 2.1471 m, at most 1.6200 m']
all impossible legs in the R1 tracks:
   S1 A 0.70-1.10 s needs 1.1705 m, at most 0.7200 m
   S1 A 0.70-1.60 s needs 3.7696 m, at most 3.4844 m
   S1 A 0.70-1.95 s needs 4.6239 m, at most 3.5156 m
   S1 A 1.10-1.95 s needs 3.4540 m, at most 3.1644 m
   S1 A 1.60-1.95 s needs 0.8544 m, at most 0.5512 m
   S2 U 1.70-2.30 s needs 2.1471 m, at most 1.6200 m
   S2 B 0.20-0.60 s needs 0.8602 m, at most 0.7200 m
   S2 B 0.20-1.60 s needs 4.8107 m, at most 4.3822 m
   S2 B 0.60-1.60 s needs 3.9513 m, at most 3.9311 m
   S2 B 1.25-1.60 s needs 0.8602 m, at most 0.5513 m
PASS R1 scenarios 1 and 2 are rejected as a whole 
--- S1 drive, help, corner
PASS S1 U motion PASS speed/speed-up/brake/vector use ['0.71', '0.78', '0.77', '0.78']
PASS S1 A motion PASS speed/speed-up/brake/vector use ['0.72', '0.96', '0.86', '0.96']
PASS S1 B motion PASS speed/speed-up/brake/vector use ['0.26', '0.54', '0.52', '0.54']
PASS S1 d1 motion PASS speed/speed-up/brake/vector use ['0.46', '0.77', '0.66', '0.78']
PASS S1 d2 motion PASS speed/speed-up/brake/vector use ['0.78', '0.86', '0.85', '0.86']
PASS S1 d3 motion PASS speed/speed-up/brake/vector use ['0.20', '0.40', '0.39', '0.40']
PASS S1 bodies do not overlap (centres >= 0.48 m) closest 0.57 m U-d1 at 0.96 s
at pass 1.80 s: U=(1.21,2.77) |UA|=8.48 d2-U=1.26 d2-A target=7.80 d1-U=1.13
PASS S1 A is behind the arc 
PASS S1 A is set before the ball arrives pass 8.48 m at 11 m/s = 0.77 s, arrives 2.57
PASS S1 lane: ball passes d2 before a 300 ms reaction and an arm (0.95 m) does not already cover it offset 1.01 m, passes after 0.07 s
PASS S1 closeout is late: gap at A release > 1.8 m (c=0) d2 covers at most 3.94 m by 3.07 s, gap 3.86 m
EP layup 0.99 | pass A 1.36 | pass B 1.05
PASS S1 best = pass to A 
--- S2 ball screen, switch, post lob
PASS S2 U motion PASS speed/speed-up/brake/vector use ['0.62', '0.93', '0.91', '0.93']
PASS S2 B motion PASS speed/speed-up/brake/vector use ['0.90', '0.90', '0.86', '0.90']
PASS S2 d1 motion PASS speed/speed-up/brake/vector use ['0.69', '0.84', '0.82', '0.84']
PASS S2 d3 motion PASS speed/speed-up/brake/vector use ['0.70', '0.90', '0.88', '0.90']
PASS S2 A motion PASS speed/speed-up/brake/vector use ['0.76', '0.76', '0.65', '0.76']
PASS S2 d2 motion PASS speed/speed-up/brake/vector use ['0.38', '0.73', '0.69', '0.73']
PASS S2 bodies do not overlap (centres >= 0.48 m) closest 0.51 m B-d1 at 1.84 s
PASS S2 screen legal: 12 ticks set before U uses it set 2.10, legal 2.30, U within 0.75 m at 2.44
PASS S2 lob clears d3 standing reach 2.75 m 4.53 m, T=0.90 s, apex 3.36 m, 0.28 m from d3 at height 2.89 m
PASS S2 B is standing at the catch point in time 
PASS S2 d2 cannot reach the catch point first needs 2.75 m, covers at most 1.62 m
PASS S2 d1 is on the hoop side of B at the catch 0.72 m from B
if d2 has doubled B, kick-out to A 7.74 m = 0.70 s; d2 gap at A release about 3.23 m
EP U iso 0.99 | B post via lob 1.01 | A corner now 0.39 (d2 still attached)
PASS S2 is reported as a near tie, below the 0.12 switching threshold 
--- S3 miss, rebound (landing from rebound.py: x=1.84 z=1.90 t=2.13 at 2.6 m)
PASS S3 U motion PASS speed/speed-up/brake/vector use ['0.19', '0.47', '0.45', '0.47']
PASS S3 B motion PASS speed/speed-up/brake/vector use ['0.31', '0.93', '0.89', '0.93']
PASS S3 d3 motion PASS speed/speed-up/brake/vector use ['0.20', '0.87', '0.83', '0.87']
PASS S3 A motion PASS speed/speed-up/brake/vector use ['0.27', '0.60', '0.57', '0.60']
PASS S3 d1 motion PASS speed/speed-up/brake/vector use ['0.40', '0.42', '0.22', '0.42']
PASS S3 d2 motion PASS speed/speed-up/brake/vector use ['0.41', '0.59', '0.56', '0.59']
PASS S3 bodies do not overlap (centres >= 0.48 m) closest 0.53 m B-d3 at 0.64 s
PASS S3 B: standing until rim information (1.37 s), then in reach 0.42 m from landing at 2.00 s
PASS S3 d3: standing until rim information (1.37 s), then in reach 0.17 m from landing at 2.00 s
earliest at the loose ball (0.15 s + acceleration, 0.3 m reach): {'d1': 0.4, 'U': 1.08, 'd2': 0.99, 'A': 1.28}
PASS S3 only d1 should chase: next team-mate is > 0.25 s later 
ALL PASS
```

### R2-B4：依賴、gate、植入缺陷（`tasks.py`）
```text
tasks 24 direct edges 46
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
PASS no cycle, no unknown task
PASS T03 has T19 (iOS install) upstream
PASS T14 has T19 (iOS install) upstream
PASS T15 has T19 (iOS install) upstream
PASS T21 has T19 (iOS install) upstream
PASS T23 has T19 (iOS install) upstream
PASS T15 dunk/layup replay after T12, T13
PASS T16 audio after T15
PASS T21 owner test after touch T14
PASS T21 rates hand change, layup and dunk: T10, T12, T13 upstream
PASS T17 includes T06 and every G1 task
PASS T22 after T17
PASS T18 not upstream of G1
PASS T00 carries the whole P1 blocking set
PASS T11 waits for OD-19
PASS T18 needs OD-07 and OD-18
--- planted defects must be rejected
PASS rejected: T21 without T12 ['T21 rates hand change, layup and dunk: T10, T12, T13 upstream']
PASS rejected: T21 without T13 ['T21 rates hand change, layup and dunk: T10, T12, T13 upstream']
PASS rejected: T21 without T14 ['T21 owner test after touch T14']
PASS rejected: T15 without T12 ['T15 dunk/layup replay after T12, T13']
PASS rejected: T17 without T06 ['T17 includes T06 and every G1 task']
PASS rejected: cycle T05 -> T17 ['no cycle, no unknown task']
PASS rejected: T00 gate without OD-11 ['T00 carries the whole P1 blocking set']
PASS rejected: T00 gate without OD-17 ['T00 carries the whole P1 blocking set']
| 依賴→ | 00 | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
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
| **T21** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ● | ● | ● | ● |  |  |  |  | ○ |  | — |  |  |
| **T22** | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● |  | ○ | ○ | ○ | — | ○ |
| **T23** | ○ | ○ | ○ | ● |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | ○ |  |  |  | — |
ALL PASS
```

### 全部檢查器的植入缺陷（`mutants.py`）
```text
PASS baseline without any defect: ai_scenarios.py
PASS baseline without any defect: build_identity.py
PASS baseline without any defect: cases.py
PASS baseline without any defect: input_queue.py
PASS baseline without any defect: pacing.py
PASS baseline without any defect: regress_scoring.py
PASS baseline without any defect: rules.py
PASS baseline without any defect: tasks.py
PASS scoring judged at the step end again (the R1 defect) -> rejected: FAIL R2 counts it exactly once at every rate 
PASS arm height loosened to 0.05 m -> rejected: FAIL arm height is still 0.12 m: 0.1201 arms, 0.1199 does not 
PASS from-below flag ignored -> rejected: FAIL up through the hoop, over the rim, off the board, back in [(1, 'board'), (1, 'board'), (1, 'board'), (1, 
PASS latch ignored -> rejected: FAIL two legal passes in one live ball: latched to 1 
PASS never scores -> rejected: FAIL zero-error close 2 v=4.92 T=1.05 touch=[]
PASS rim centre line back to 0.225 -> rejected: FAIL inner radius is 0.225 m and centre line is inner radius + tube 
PASS shot clock kills a clean swish -> rejected: FAIL released, shot clock expires, clean swish 2 ('VIOLATION', 0, 'HELD>SHOOTING')
PASS block skips BLOCKED -> rejected: FAIL ... blocked after the horn: violation ('VIOLATION', 0, 'HELD>SHOOTING>LOOSE')
PASS release at the horn counts -> rejected: FAIL same TOI: release and shot clock -> too late ('PLAY', 0, 'HELD>SHOOTING')
PASS corner run set 0.35 s earlier -> rejected: FAIL S1 A motion FAIL speed/speed-up/brake/vector use ['0.70-2.05 s needs 4.6239 m, at most 4.1006 m', '1.20-2
PASS sharp turn ignored: velocity reversed at a knot -> rejected: FAIL S1 U motion UNPROVEN speed/speed-up/brake/vector use ['0.89', '4.19', '4.60', '4.61']
PASS speed cap raised to rescue R1 -> rejected: FAIL rejected: S2 B sprint to the screen, set at 1.6 ['0.89', '0.74', '1.55', '0.74']
PASS T21 loses T12 -> rejected: FAIL T21 rates hand change, layup and dunk: T10, T12, T13 upstream
PASS T21 loses T13 -> rejected: FAIL T21 rates hand change, layup and dunk: T10, T12, T13 upstream
PASS early frames cancel late ones -> rejected: FAIL hitch time of 60 FPS on 120 Hz: alternating early/late (average is right) 0.0 ms/s = half the frames x on
PASS 30 FPS judged with m=1 -> rejected: FAIL 60 FPS on 120 Hz: stable                                   -> rejected {'late_per_min': 3599.96, 'hitch_m
PASS 8-tick buffer eats the queued shot -> rejected: FAIL shoot at tick 5, held: starts at the catch, tick 27 [(5, 'SHOOT', 'QUEUED'), (14, 'SHOOT', 'EXPIRED')]
PASS manifest check skipped -> rejected: FAIL mixed build rejected
18 planted defects, 0 not caught or broken baseline
ALL PASS
```

### 文件檢查器的植入缺陷（在臨時副本內）（`check_docs_mutants.py`）
```text
PASS no defect -> exit 0 
PASS T21 row loses T12 -> exit 1 FAIL deps T21 {'T13', 'T14', 'T11'} ['T11', 'T12', 'T13', 'T14']
PASS one copy of the P1 set loses OD-11 -> exit 1 FAIL P1 decision sets [['OD-01', 'OD-02', 'OD-08', 'OD-10', 'OD-11', 'OD-15', 'OD-16', 'OD-17'], ['OD-01', 'OD-02', 'OD-
PASS T00 row no longer cites the P1 set -> exit 1 FAIL docs/13 T00 does not reference the canonical set
PASS tasks.py T00 gate loses OD-17 -> exit 1 FAIL tasks.py T00 gate differs from the canonical set ('OD-01', 'OD-02', 'OD-08', 'OD-10', 'OD-11', 'OD-15', 'OD-16') ['
PASS dependency matrix cell changed -> exit 1 FAIL dependency matrix in docs/13 differs from tasks.py
PASS OD-19 missing in Master -> exit 1 FAIL gate OD missing in Master T11 ('OD-19',)
PASS stale rule returns -> exit 1 FAIL stale v0.1 rule docs/07-PHYSICS-SPEC.md
PASS unknown CR cited -> exit 1 FAIL unknown CR {'(planted CR id)'}
PASS R1 evidence edited -> exit 1 FAIL R1 evidence changed
PASS __pycache__ left behind -> exit 1 FAIL __pycache__ left in the repository
PASS broken link -> exit 1 FAIL link README.md docs/reviews/PHASE-0-R9-FINDING-RESOLUTION.md
PASS verifier without exit code -> exit 1 FAIL verifier without exit code docs/evidence/phase0-r2/calc/zz.py
12 planted defects, 0 problems
```

### R2-I1：pacing（`pacing.py`）
```text
m by mode: {'60 FPS on 60 Hz': 1.0, '60 FPS on 120 Hz': 2.0, '30 FPS on 60 Hz': 2.0, '30 FPS on 120 Hz': 4.0}
PASS 60 FPS on 60 Hz: stable                                    -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 1, 'p99': 1, 'stall': 0, 'suspended': 0}
PASS 60 FPS on 60 Hz: one refresh late, 1/min                   -> accepted {'late_per_min': 1.0, 'hitch_ms_s': 0.28, 'early': 0, 'p95': 1, 'p99': 1, 'stall': 0, 'suspended': 0}
PASS 60 FPS on 60 Hz: one refresh late, 40/min                  -> rejected {'late_per_min': 39.56, 'hitch_ms_s': 10.99, 'early': 0, 'p95': 1, 'p99': 2, 'stall': 0, 'suspended': 0}
PASS 60 FPS on 60 Hz: 400 ms stall                              -> rejected {'late_per_min': 0.99, 'hitch_ms_s': 6.35, 'early': 0, 'p95': 1, 'p99': 1, 'stall': 1, 'suspended': 0}
PASS 60 FPS on 60 Hz: 20 s background with event                -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 1, 'p99': 1, 'stall': 0, 'suspended': 1}
PASS 60 FPS on 60 Hz: 20 s gap without event                    -> rejected {'late_per_min': 0.75, 'hitch_ms_s': 249.84, 'early': 0, 'p95': 1, 'p99': 1, 'stall': 1, 'suspended': 0}
PASS 60 FPS on 120 Hz: stable                                   -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
PASS 60 FPS on 120 Hz: one refresh late, 1/min                  -> accepted {'late_per_min': 1.0, 'hitch_ms_s': 0.14, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
PASS 60 FPS on 120 Hz: one refresh late, 40/min                 -> rejected {'late_per_min': 39.78, 'hitch_ms_s': 5.52, 'early': 0, 'p95': 2, 'p99': 3, 'stall': 0, 'suspended': 0}
PASS 60 FPS on 120 Hz: 400 ms stall                             -> rejected {'late_per_min': 0.99, 'hitch_ms_s': 6.35, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 1, 'suspended': 0}
PASS 60 FPS on 120 Hz: 20 s background with event               -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 1}
PASS 60 FPS on 120 Hz: 20 s gap without event                   -> rejected {'late_per_min': 0.75, 'hitch_ms_s': 249.84, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 1, 'suspended': 0}
PASS 60 FPS on 120 Hz: alternating early/late (average is right) -> rejected {'late_per_min': 1800.0, 'hitch_ms_s': 250.0, 'early': 1800, 'p95': 3, 'p99': 3, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 60 Hz: stable                                    -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 60 Hz: one refresh late, 3/min                   -> accepted {'late_per_min': 3.0, 'hitch_ms_s': 0.83, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 60 Hz: one refresh late, 40/min                  -> rejected {'late_per_min': 39.56, 'hitch_ms_s': 10.99, 'early': 0, 'p95': 2, 'p99': 3, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 60 Hz: 400 ms stall                              -> rejected {'late_per_min': 0.99, 'hitch_ms_s': 6.07, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 1, 'suspended': 0}
PASS 30 FPS on 60 Hz: 20 s background with event                -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 0, 'suspended': 1}
PASS 30 FPS on 60 Hz: 20 s gap without event                    -> rejected {'late_per_min': 0.75, 'hitch_ms_s': 249.67, 'early': 0, 'p95': 2, 'p99': 2, 'stall': 1, 'suspended': 0}
PASS 30 FPS on 60 Hz: alternating early/late (average is right) -> rejected {'late_per_min': 900.0, 'hitch_ms_s': 250.0, 'early': 900, 'p95': 3, 'p99': 3, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 120 Hz: stable                                   -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 4, 'p99': 4, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 120 Hz: one refresh late, 3/min                  -> accepted {'late_per_min': 3.0, 'hitch_ms_s': 0.42, 'early': 0, 'p95': 4, 'p99': 4, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 120 Hz: one refresh late, 40/min                 -> rejected {'late_per_min': 39.78, 'hitch_ms_s': 5.52, 'early': 0, 'p95': 4, 'p99': 5, 'stall': 0, 'suspended': 0}
PASS 30 FPS on 120 Hz: 400 ms stall                             -> rejected {'late_per_min': 0.99, 'hitch_ms_s': 6.07, 'early': 0, 'p95': 4, 'p99': 4, 'stall': 1, 'suspended': 0}
PASS 30 FPS on 120 Hz: 20 s background with event               -> accepted {'late_per_min': 0.0, 'hitch_ms_s': 0.0, 'early': 0, 'p95': 4, 'p99': 4, 'stall': 0, 'suspended': 1}
PASS 30 FPS on 120 Hz: 20 s gap without event                   -> rejected {'late_per_min': 0.75, 'hitch_ms_s': 249.67, 'early': 0, 'p95': 4, 'p99': 4, 'stall': 1, 'suspended': 0}
PASS 30 FPS on 120 Hz: alternating early/late (average is right) -> rejected {'late_per_min': 900.0, 'hitch_ms_s': 125.0, 'early': 900, 'p95': 5, 'p99': 5, 'stall': 0, 'suspended': 0}
PASS hitch time of 60 FPS on 120 Hz: alternating early/late (average is right) 250.0 ms/s = half the frames x one refresh
PASS hitch time of 30 FPS on 60 Hz: alternating early/late (average is right) 250.0 ms/s = half the frames x one refresh
PASS hitch time of 30 FPS on 120 Hz: alternating early/late (average is right) 125.0 ms/s = half the frames x one refresh
PASS mutant (early cancels late) would hide the hitch time of ['60 FPS on 120 Hz: alternating early/late (average is right)', '30 FPS on 60 Hz: alternating early/late (average is right)', '30 FPS on 120 Hz: alternating early/late (average is right)']
variable refresh, 60 target, tolerance 1 ms: stable (0.0, 0.0) | one frame 4.2 ms late then early (1.0, 0.07) | 40 such/min (39.89, 2.79)
PASS grid metric at 120 Hz rounds a 4.2 ms slip to 39.89 late/min; raw lateness must be stored as well
ALL PASS
```

### R2-I1：時間戳離線模型及取樣量化（`timing.py`）
```text
receipt       30 FPS: misjudged 33.5%, P95 err 31.7 ms | 60 FPS: misjudged 16.7%, P95 err 15.8 ms | 120 FPS: misjudged  8.3%, P95 err  7.9 ms |
receipt-half  30 FPS: misjudged 17.0%, P95 err 15.8 ms | 60 FPS: misjudged  8.5%, P95 err  7.9 ms | 120 FPS: misjudged  4.2%, P95 err  4.0 ms |
stamp +-1ms   30 FPS: misjudged  1.1%, P95 err  1.0 ms | 60 FPS: misjudged  1.1%, P95 err  1.0 ms | 120 FPS: misjudged  1.1%, P95 err  1.0 ms |
stamp exact   30 FPS: misjudged  0.0%, P95 err  0.0 ms | 60 FPS: misjudged  0.0%, P95 err  0.0 ms | 120 FPS: misjudged  0.0%, P95 err  0.0 ms |
sensitivity, receipt time, normal timing error sd 27 / 44 / 75 ms: 30 FPS 35.4%/35.1%/28.4% 60 FPS 17.5%/18.0%/14.2% 120 FPS 8.7%/9.0%/7.1%
  touch sampling  60 Hz digitiser sampling only                        P95 7.91 ms after removing the constant offset
  touch sampling  60 Hz + 1 ms (sd) instrument                         P95 8.29 ms after removing the constant offset
  touch sampling  60 Hz + 240 fps camera (4.17 ms frames, both ends)   P95 9.01 ms after removing the constant offset
  touch sampling 120 Hz digitiser sampling only                        P95 3.96 ms after removing the constant offset
  touch sampling 120 Hz + 1 ms (sd) instrument                         P95 4.62 ms after removing the constant offset
  touch sampling 120 Hz + 240 fps camera (4.17 ms frames, both ends)   P95 5.54 ms after removing the constant offset
  touch sampling 240 Hz digitiser sampling only                        P95 1.98 ms after removing the constant offset
  touch sampling 240 Hz + 1 ms (sd) instrument                         P95 2.96 ms after removing the constant offset
  touch sampling 240 Hz + 240 fps camera (4.17 ms frames, both ends)   P95 4.03 ms after removing the constant offset
PASS exact event time is judged identically at any FPS
```

### R2-I2：輸入佇列（`input_queue.py`）
```text
PASS shoot at tick 5, held: starts at the catch, tick 27 [(5, 'SHOOT', 'QUEUED'), (27, 'SHOOT', 'STARTED')]
PASS shoot at tick 5, let go at 15: withdrawn, never a surprise shot [(5, 'SHOOT', 'QUEUED'), (15, 'SHOOT', 'CANCELLED_BY_RELEASE')]
PASS shoot then pass: last press wins [(5, 'SHOOT', 'QUEUED'), (12, 'SHOOT', 'REPLACED'), (12, 'PASS', 'QUEUED'), (27, 'PASS', 'STARTED')]
PASS shoot and pass in the same tick: shoot wins, pass is told so [(9, 'SHOOT', 'QUEUED'), (9, 'PASS', 'REJECTED_SAME_TICK'), (27, 'SHOOT', 'STARTED')]
PASS stolen at 18: queue cleared, nothing fires later [(5, 'SHOOT', 'QUEUED'), (18, 'SHOOT', 'CLEARED_LOST_BALL')]
PASS steal and press in the same tick: no ball [(18, 'PASS', 'REJECTED_NO_BALL')]
PASS hard stop and cut while queued: feet now, shot at the catch [(5, 'SHOOT', 'QUEUED'), (8, 'FEET', 'NOW'), (20, 'FEET', 'NOW'), (27, 'SHOOT', 'STARTED')]
PASS late catch +2: queue waits for the real catch [(5, 'SHOOT', 'QUEUED'), (29, 'SHOOT', 'STARTED')]
PASS press before the ball leaves the hand: immediate [(3, 'PASS', 'STARTED')]
PASS press on the catch tick: immediate [(27, 'SHOOT', 'STARTED')]
PASS mutant rejected: the 8-tick buffer also applied to the airborne ball (R1 text): shot at tick 5 is lost (7 cases)
PASS mutant rejected: queue survives a steal (1 cases)
touch zones on 844x390 pt: old stick zone 0-40% overlapped the central band (27.5-72.5%) by 12.5% = 106 pt; new spawn zone 47-232 pt = 185 pt usable; right zone needs 56+10+72 = 138 pt of 185
ALL PASS
```

### σ 與命中率（`shots.py`）
```text
seeds 101-104, 5,000 each; same normals for every cell; SE at p=.65 is 0.34 pp
ca   d=6.75 sigma=0.090 Rc=0.225 make=67.035% maxpen=1.3e-05
ca   d=6.75 sigma=0.090 Rc=0.234 make=72.390% maxpen=4.2e-06
240  d=6.75 sigma=0.090 Rc=0.234 make=72.390% maxpen=2.1e-05
sigma   0.030  0.045  0.060  0.075  0.090  0.105  0.120  0.140  0.160  0.200  0.250  0.320
d=4.60   99.0   93.8   87.0   79.6   72.3   64.5   57.0   48.3   40.5   29.6   21.7   16.0
d=6.75   99.2   94.3   87.5   80.0   72.4   64.3   56.5   47.8   40.0   29.0   21.3   15.7
max penetration 5.1e-05 m
```

### v0.1 公式對 45 格目標（`matrix.py`）
```text
cell                         1.5 m             4.6 m             6.0 m             6.9 m             8.0 m   (target / v0.1 formula / gap pp)
c=0.0 perfect     96/ 99.1/ +3.1   82/ 97.0/+15.0   78/ 96.1/+18.1   72/ 95.4/+23.4   60/ 94.6/+34.6
c=0.0 good        86/ 92.9/ +6.9   62/ 79.9/+17.9   56/ 76.8/+20.8   48/ 75.0/+27.0   38/ 72.4/+34.4
c=0.0 other       62/ 84.0/+22.0   36/ 67.7/+31.7   31/ 63.6/+32.6   26/ 61.1/+35.1   18/ 58.2/+40.2
c=0.4 perfect     86/ 97.5/+11.5   66/ 90.7/+24.7   61/ 88.9/+27.9   55/ 87.8/+32.8   43/ 86.4/+43.4
c=0.4 good        68/ 80.1/+12.1   46/ 64.2/+18.2   40/ 59.5/+19.5   34/ 56.9/+22.9   25/ 53.2/+28.2
c=0.4 other       45/ 68.4/+23.4   24/ 50.6/+26.6   20/ 45.6/+25.6   17/ 42.9/+25.9   11/ 39.6/+28.6
c=0.8 perfect     72/ 94.9/+22.9   50/ 83.9/+33.9   45/ 81.2/+36.2   40/ 79.4/+39.4   29/ 77.1/+48.1
c=0.8 good        50/ 68.0/+18.0   32/ 50.0/+18.0   27/ 45.0/+18.0   23/ 42.2/+19.2   16/ 38.9/+22.9
c=0.8 other       30/ 55.1/+25.1   14/ 36.9/+22.9   12/ 32.6/+20.6   10/ 30.4/+20.4    6/ 28.0/+22.0
cells outside +-2 pp: 45 of 45
P-4 check at 6.9 m: r50 perfect 93.0 vs r85 good 79.3
```

### R2-I3：各距離校準曲線（`calibrate.py`）
```text
calibration seeds (301, 302, 303, 304) | 4000 shots per point | reference shooter r=70, S(70)=1 by definition
d=1.5 good  0.020:100.0 0.040:98.7 0.060:96.7 0.080:91.2 0.100:83.0 0.125:71.5 0.150:62.0 0.180:52.3 0.220:43.1 0.280:33.9 0.360:26.8 0.450:19.7 0.480:17.8
d=1.5 other 0.020:99.3 0.040:98.2 0.060:95.5 0.080:90.2 0.100:80.5 0.125:70.8 0.150:60.8 0.180:52.6 0.220:43.4 0.280:33.4 0.360:26.4 0.450:19.9 0.480:18.2
d=4.6 good  0.020:100.0 0.040:96.3 0.060:86.8 0.080:77.3 0.100:66.0 0.125:54.6 0.150:44.4 0.180:34.5 0.220:26.1 0.280:19.7 0.360:15.0 0.450:10.9 0.600:8.2 0.800:5.2 1.000:3.4
d=4.6 other 0.020:96.2 0.040:89.7 0.060:82.1 0.080:73.6 0.100:64.2 0.125:53.4 0.150:43.5 0.180:34.0 0.220:26.4 0.280:19.2 0.360:15.3 0.450:11.3 0.600:8.1 0.800:5.4 1.000:3.4
d=6.0 good  0.020:100.0 0.040:96.6 0.060:87.3 0.080:77.5 0.100:66.0 0.125:54.2 0.150:43.9 0.180:34.1 0.220:25.9 0.280:19.2 0.360:14.5 0.450:10.8 0.600:7.9 0.800:5.1 1.000:3.4
d=6.0 other 0.020:96.6 0.040:89.8 0.060:82.6 0.080:73.6 0.100:64.0 0.125:53.0 0.150:43.2 0.180:33.8 0.220:25.6 0.280:19.0 0.360:14.9 0.450:11.1 0.600:8.0 0.800:5.2 1.000:3.2
d=6.9 good  0.020:100.0 0.040:96.8 0.060:87.5 0.080:77.4 0.100:66.0 0.125:54.1 0.150:43.6 0.180:34.0 0.220:25.8 0.280:19.2 0.360:14.3 0.450:10.7 0.600:7.8 0.800:5.0 1.000:3.3
d=6.9 other 0.020:96.5 0.040:89.8 0.060:82.7 0.080:73.5 0.100:64.0 0.125:52.7 0.150:43.1 0.180:33.8 0.220:25.6 0.280:19.0 0.360:14.8 0.450:11.0 0.600:8.1 0.800:5.1 1.000:3.2
d=8.0 good  0.020:100.0 0.040:96.9 0.060:87.7 0.080:77.3 0.100:66.2 0.125:54.1 0.150:43.6 0.180:33.8 0.220:25.6 0.280:19.1 0.360:14.3 0.450:10.5 0.600:7.7 0.800:5.0 1.000:3.2
d=8.0 other 0.020:96.6 0.040:90.1 0.060:82.8 0.080:73.5 0.100:64.1 0.125:52.5 0.150:43.1 0.180:33.4 0.220:25.5 0.280:18.8 0.360:14.8 0.450:10.9 0.600:8.0 0.800:5.1 1.000:3.1
--- reachability: lowest make% at the sigma cap versus lowest target
d=1.5 cap sigma 0.48: floor 18.2%, target 30% -> reachable
d=4.6 cap sigma 1.00: floor 3.4%, target 14% -> reachable
d=6.0 cap sigma 1.00: floor 3.2%, target 12% -> reachable
d=6.9 cap sigma 1.00: floor 3.2%, target 10% -> reachable
d=8.0 cap sigma 1.00: floor 3.1%, target 6% -> reachable
cells whose exact target needs sigma above the cap: []
--- sigma table (reference shooter)
                     1.5 m     4.6 m     6.0 m     6.9 m     8.0 m
c=0.0 perfect         0.062     0.069     0.079     0.089     0.112
c=0.0 good            0.092     0.108     0.121     0.139     0.166
c=0.0 other           0.147     0.173     0.193     0.218     0.295
c=0.4 perfect         0.092     0.100     0.110     0.123     0.152
c=0.4 good            0.134     0.146     0.161     0.180     0.225
c=0.4 other           0.212     0.238     0.270     0.315     0.449
c=0.8 perfect         0.124     0.136     0.147     0.161     0.202
c=0.8 good            0.189     0.191     0.214     0.243     0.330
c=0.8 other           0.316     0.388     0.427     0.496     0.729
--- can ANY product sigma=s0*D(d)*T(timing)*C(contest) hold all 45 cells?
+-2 pp exactly                                 INFEASIBLE, certificate gap 0.099 in ln(sigma): ((0.4, 'perfect', 0), (0.8, 'other', 4), (0.4, 'other', 0), (0.8, 'perfect', 4))
   projection search: 28 of 45 cells satisfied 
+-2 pp plus 3 s.e. of the calibration curve    no 2x2 certificate; largest margin -0.172. Not excluded.
   projection search: 45 of 45 cells satisfied []
```

### R2-I3：獨立 seed 驗證（`validate.py`）
```text
validation seeds (901, 902, 903, 904) table: 10000 per cell (s.e. <= 0.50 pp), product: 8000
--- sigma table make%% minus target
c=0.0 perfect   +0.0  +0.6  -0.5  -0.1  -0.5
c=0.0 good      -0.3  -0.4  -0.6  -0.7  -0.6
c=0.0 other     +0.5  -0.9  -0.9  -0.8  -0.7
c=0.4 perfect   -0.3  -0.5  -0.3  -0.7  -0.5
c=0.4 good      -0.0  -0.6  -0.6  -0.4  -0.9
c=0.4 other     -1.4  -1.2  -0.9  -1.0  -0.2
c=0.8 perfect   -0.1  -1.0  -0.7  -0.6  -0.6
c=0.8 good      -0.7  -0.9  -1.0  -1.1  -0.6
c=0.8 other     -1.1  -0.7  -0.3  -0.4  -0.5
within 2 pp: 45 of 45 (first 15: 15); worst -1.4
--- best product found make%% minus target
c=0.0 perfect   +0.9  +3.1  +3.4  +3.1  +1.2
c=0.0 good      +1.4  +4.0  +4.1  +4.0  -1.1
c=0.0 other     -4.4  -3.4  -3.2  -3.4  -1.8
c=0.4 perfect   +3.5  +3.0  +2.2  +0.5  -3.2
c=0.4 good      +2.2  -0.6  -1.0  -2.3  -3.6
c=0.4 other     -5.4  -4.4  -2.9  -2.4  -0.2
c=0.8 perfect   +1.6  -0.0  -1.3  -4.0  -5.1
c=0.8 good      +1.0  -4.0  -3.6  -3.4  -1.7
c=0.8 other     -2.5  -0.6  -0.3  +0.1  +0.7
within 2 pp: 18 of 45 (first 15: 5); worst -5.4
ratings at 6.9 m, open: r50 perfect 65.1 | r85 good 53.3 | r50 good 40.5 | r99 good 59.4
PASS timing beats rating (r50 perfect > r85 good) and ratings still order
```

### R2-I3：乘積模型的可行性（`product_certificate.py`）
```text
P d=1.5 perfect sigma=0.0855 make=89.083% > 88 by 11.0 s.e. -> established
Q d=8.0 other   sigma=0.5750 make=7.905% > 8 by 1.6 s.e. -> NOT established
X d=1.5 other   sigma=0.2260 make=41.365% < 43 by 10.5 s.e. -> established
Y d=8.0 perfect sigma=0.2150 make=26.097% < 27 by 6.5 s.e. -> established
sP*sQ=0.04916, sX*sY=0.04859
RESULT: undecided
```

### R2-I4：六 clip 估算（`pilot.py`）
```text
PASS split adds up to the R1 per-clip estimate [1.5, 3.0, 5.0]
  automated run + reading its report     per clip 0.2/0.3/0.5 h | six clips 1.2/1.8/3.0 h
  human Blender cleanup                  per clip 0.9/1.8/3.0 h | six clips 5.4/10.8/18.0 h
  visual review by Owner                 per clip 0.2/0.4/0.6 h | six clips 1.2/2.4/3.6 h
  rework                                 per clip 0.2/0.5/0.9 h | six clips 1.2/3.0/5.4 h
script writing by the agent: 8 tools x 20k-60k tokens x 7.25 s/1k = 19-58 min, plus debugging on real clips (unknown)
Owner hours for all 22 clips, by who does the cleanup and rework that automation leaves over
  share automated    Owner does the rest          someone else does the rest (Owner reviews only)
    0%                28.6 /  59.4 /  99.0 h              4.4 /   8.8 /  13.2 h
   30%                21.3 /  44.2 /  73.3 h              4.4 /   8.8 /  13.2 h
   60%                14.1 /  29.0 /  47.5 h              4.4 /   8.8 /  13.2 h
the automated shares are sensitivity inputs, not predictions; the pilot measures them
re-estimate after the pilot: remaining = sum over 16 clips of (measured median of its difficulty class) x (1 + measured rework rate); range = min..max of the class
```

### 射失落點（`rebound.py`）
```text
flight to hoop centre 1.28 s; misses with contact 1744 of 3000
x P10/50/90: -2.12 1.14 3.12
z P10/50/90: -0.16 1.09 2.06
t P10/50/90: 1.66 2.07 2.30
right-side (x>0) share 0.62
example x=3.45 z=1.08 t=2.03 z1=0.67 z2=-2.29 ['board', 'rim']
example x=1.84 z=1.90 t=2.13 z1=-0.14 z2=-2.26 ['board', 'rim']
example x=2.94 z=1.23 t=2.07 z1=-0.74 z2=0.15 ['board', 'rim']
example x=2.75 z=1.17 t=2.33 z1=2.03 z2=0.02 ['board', 'rim']
example x=2.88 z=1.06 t=2.33 z1=2.02 z2=-0.22 ['board', 'rim']
example x=3.01 z=1.94 t=1.97 z1=-0.62 z2=2.47 ['rim']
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
ALL PASS
```

### 運球（`dribble.py`）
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

### 工時（`effort.py`）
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
