# 工作交接

更新：2026-12-22｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.0.0-rc.2`

## 現況
可由頭玩到尾的離線 3v3：六名角色加自創球員、三個球場、教學、練習、快速比賽（1／2／3 人）、街頭之路十二關、守擂、成長、默契、戰術、挑戰、紀錄、賽後拆解、重播。鍵盤、手掣、觸控。Web 及 macOS 可建置及執行。

## 指令
- 測試 `tests/all.sh`（`--long` 為發行前）；建置 `python3 tools/build.py web macos`；本機試玩 Web：在 `../builds/site` 執行 `python3 -m http.server 8766`。
- 改 UI 文字後：`tools/pipeline/fonts.py`，然後 `python3 tests/assets.py --write`。
- 錄影 `tools/record.gd`；圖示 `tools/pipeline/icon.py`。

## 下一個可執行動作
見 `next-actions.md`。驗證狀態見 `docs/23-VERIFICATION-STATUS.md`，缺陷見 `known-issues.md`。

## 並行工作（2026-12-22 15:45 起）
餘下工作副本 `../wt-sim`、`../wt-ai`（ui、anim 已合併）。**兩者由改寫歷史前的 commit `2a58f82` 開出，合併前必須 `git rebase --onto main 2a58f82`，不可直接推送，否則電郵會再次公開。**各 agent 只改自己範圍；完成後逐個審查再合併。改過 sim 或 AI 必須重跑 `tests/balance.py matches=700` 及 `tests/ai_ladder.py matches=1600`。中斷後先看各分支有沒有未提交修改，不可直接刪除。合併後用 `git worktree remove` 清理。

匯報規則見 `docs/governance/AMENDMENT-003-PROGRESS-REPORTING.md`；上次及下次時間在 `state/progress.json`。

## 環境限制
沒有 Xcode、簽署、實體 iPhone、真人測試者。這些項目一律 PENDING，不可用桌面結果代替。
