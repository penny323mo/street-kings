# ADR-004 — 籃球採用自訂解析式 solver

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
籃球形狀固定、接觸物少，但要求預測、headless 及準確框面。

## 決定
60 Hz tick、四 substeps；torus、平面、capsule 碰撞；Jolt 只作裝飾。

## 替代方案
Jolt RigidBody：少寫程式，但預測、薄框及積分控制較弱。命中率預製軌跡：不可信。

## 後果
需自行驗證；不支援任意道具碰撞。

## 驗證或重評
P1-T05、T06

## R1 修訂建議（PROPOSED，未批准）
- Torus 中心線改為 0.234 m；內半徑維持 0.225 m。
- 離散最近點改為 signed distance＋conservative advancement 的 TOI；同一 TOI 多接觸逐一處理；持續接觸用貼面滑動。
- 理由：離線案例中，離散檢查在 40 m/s、60 Hz 完全漏判撞框，在 12.6 m/s 穿入 29 mm；TOI 為 0。
- 代價：迭代次數不固定，GDScript 成本須在 P1-T05／T15 量度；≤ 0.4 ms 目標不變。

## R2 修訂建議（PROPOSED，未批准）
- Armed 以球心越過中心線圓柱的真正時刻判定，不用 step 結束位置；所有路徑共用一個計分函式。
- `armed` 只由 Scoring 寫入；BallAuthority 只發 `DUNK_RELEASE_LEGAL`。
- 證據：R1 在 4,000 球中有 33 球受計算頻率影響，修正後 0；0.12 m 門檻不變。
