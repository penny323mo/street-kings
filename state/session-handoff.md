# 工作交接

更新：2026-12-22｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.0.0-rc.3`

## 下一個可執行動作：完成 `fix/owner-feedback-1`（KI-24）
分支已包含 `swarm/sim`（已 rebase 到新歷史）及 Owner 回報的修正。量度腳本在 `docs/evidence/feedback-1/`（去掉 `.txt` 即可執行）。

已量度（AUTOMATED_VERIFIED，非真機）：輕按射波 0/60 → 60/60 射出；衝刺後 59/60；籃網空心入球擺動 0.3 → 約 18 cm，30 及 60 FPS 接近；手伸到肩後（搶板）12.8% → 1.0%，手腕過度屈曲約 10% → 0.1%。

未完成，按次序：
1. 花式後射波仍未全部成功：同一 tick 出現花式及射波時 `SAME_TICK` 拒絕（35/60）；spin 後 25/60 在 90 ticks 內未射出。輕按到出手約 0.8–1.1 秒，仍偏慢，要量度哪一段最長。
2. `anim_contact` 有 1 項不合格：先看是入樽 jump P95（`swarm/sim` 已有 179.9 mm，上限 170）還是新改動；**不可放寬上限**。
3. 籃網擺動偏大（掂邊入球到 22 cm 上限），收細到自然；用 `look.gd` 類近鏡截圖目視接波、籃網。
4. 為輕按射波、動作期間保留按鍵、滑動換掣、向下掃假動作、籃網、設定加正式測試；`accept_sim` 加入 `tests/all.sh`；更新 `docs/09` §2.1（觸控輕按＝射波、按鍵保留至動作完）。
5. 合併 `swarm/ai`（由舊歷史開出：`git rebase --onto main 2a58f82 swarm/ai`，未 rebase 不可推送）。
6. 重跑全套、`balance.py matches=700`、`ai_ladder.py matches=1600`、soak、mutants，再出 rc.4，更新 GitHub Pages 及 Vercel 固定網址。
7. 問 Owner：「商店」指哪個畫面（遊戲沒有商店），以及幀數顯示的數字（KI-23）。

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
