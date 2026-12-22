"""Builds ../RESULTS.md from ../out/*.txt (captured output, not retyped)."""
import sys; sys.dont_write_bytecode=True
import os
D=os.path.dirname(os.path.abspath(__file__)); O=os.path.join(D,'../out/')
L=[('regress_scoring','R2-B1：第 309 球、頻率不變性、反例'),('cases','碰撞及計分案例'),('rules','R2-B2：事件、pending shot、狀態'),('ai_scenarios','R2-B3：AI 運動'),('tasks','R2-B4：依賴、gate、植入缺陷'),('mutants','全部檢查器的植入缺陷'),('check_docs_mutants','文件檢查器的植入缺陷（在臨時副本內）'),('pacing','R2-I1：pacing'),('timing','R2-I1：時間戳離線模型及取樣量化'),('input_queue','R2-I2：輸入佇列'),('shots','σ 與命中率'),('matrix','v0.1 公式對 45 格目標'),('calibrate','R2-I3：各距離校準曲線'),('validate','R2-I3：獨立 seed 驗證'),('product_certificate','R2-I3：乘積模型的可行性'),('pilot','R2-I4：六 clip 估算'),('rebound','射失落點'),('build_identity','Build identity'),('dribble','運球'),('effort','工時')]
o=['''# Phase 0 R2 — 離線驗算結果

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
''']
for f,t in L: o.append('### %s（`%s.py`）\n```text\n%s\n```\n\n'%(t,f,open(O+f+'.txt').read().strip()))
open(os.path.join(D,'../RESULTS.md'),'w').write(''.join(o).rstrip('\n')+'\n')
