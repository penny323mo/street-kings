# ADR-014 — 重播以重新模擬實現

狀態：**ACCEPTED**（Amendment 002 授權；作者決定，未經獨立審核）｜2026-12-22

## 決定
只記錄設定、seed、每 tick 每人的 `Intent`、AI 難度及戰術變更。精彩重播、賽後拆解及除錯都是重新執行 simulation。除錯檔（`.skb`）另附結束時的 state hash。

## 後果
- 一場約數百 KB，可重現每一個 tick；AI 會再次思考，因此可查看當時的選項及分數（`tests/repro.gd`）。
- Simulation 規則一改，舊除錯檔便不能重現；檔案記錄 build SHA，須用同一版本。
- 重播沒有存入玩家存檔。
