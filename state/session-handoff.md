# 工作交接

更新：2026-12-22｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.0.0-rc.8`

## 必守：發佈前先自己玩
`docs/24-QUALITY-PLAN.md` 的發佈閘每一版都要做：手機尺寸、真觸控（手指編號用負數）、每個模式、逐格看改過的動作。rc.8 的這個步驟捉到四個當時自動測試沒有涵蓋的問題（現已加入測試，步數文字除外）：持球者走出畫面、連招字樣重疊、單人時有兩個沒有用的按鈕、教學步數寫錯。

## 下一個可執行動作
1. 等 Owner 對 rc.8 的手感及 A20 手機幀率（KI-29）。幀率修正只是推測，要看設定內「幀數顯示」的三個數字。
2. 主動再玩一次，選最影響樂趣的三件事做（`docs/24` 次序第 3 點）。
3. `feat/ai-coverages`：先把 `main` 合併入去，數值會因 CR-021 改變，要重新量度。`tests/accept_ai.gd` 的 005b、006、006b 未過。舊分支（`../wt-ai`）**不可推送**（舊歷史含電郵）。
4. 改過 sim 或 AI 後重跑 `balance.py` 及 `ai_ladder.py`。
5. 等 Owner：「商店」指哪個畫面；120 FPS 要原生 App（KI-31），需要 Xcode 及 Apple 帳戶。

## 現況
可由頭玩到尾的離線 3v3：六名角色加自創球員、三個球場、教學、練習、快速比賽（1／2／3 人）、街頭之路十二關、守擂、成長、默契、戰術、挑戰、紀錄、賽後拆解、重播。鍵盤、手掣、觸控。Web 及 macOS 可建置及執行。

## 指令
- 測試 `tests/all.sh`（`--long` 為發行前）；建置 `python3 tools/build.py web macos`；本機試玩 Web：在 `../builds/site` 執行 `python3 -m http.server 8766`。
- 改 UI 文字後：`tools/pipeline/fonts.py`，然後 `python3 tests/assets.py --write`。
- 錄影 `tools/record.gd`；圖示 `tools/pipeline/icon.py`。

## 下一個可執行動作
見 `next-actions.md`。驗證狀態見 `docs/23-VERIFICATION-STATUS.md`，缺陷見 `known-issues.md`。

## 並行工作（2026-12-22 15:45 起）
餘下工作副本 `../wt-ai`（ui、anim、sim 已合併；`../wt-sim` 可移除）。**它由改寫歷史前的 commit `2a58f82` 開出，合併前必須 `git rebase --onto main 2a58f82`，不可直接推送，否則電郵會再次公開。**各 agent 只改自己範圍；完成後逐個審查再合併。改過 sim 或 AI 必須重跑 `tests/balance.py matches=700` 及 `tests/ai_ladder.py matches=1600`。中斷後先看各分支有沒有未提交修改，不可直接刪除。合併後用 `git worktree remove` 清理。

匯報規則見 `docs/governance/AMENDMENT-003-PROGRESS-REPORTING.md`；上次及下次時間在 `state/progress.json`。

## 環境限制
沒有 Xcode、簽署、實體 iPhone、真人測試者。這些項目一律 PENDING，不可用桌面結果代替。
