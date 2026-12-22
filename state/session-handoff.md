# 工作交接

更新：2026-12-22｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.0.0-rc.6`

## 下一個可執行動作：完成 `feat/ai-coverages`
rc.6（高吊傳球修正、新圖示）由 `main` 發行到 GitHub Pages 及 Vercel；實際版本以兩邊的 `version.json` 為準。
1. `feat/ai-coverages` 是舊 `swarm/ai` 唯一的新 commit，已揀到 `main` 之上並解決衝突；舊分支（`../wt-ai`）**不可推送**（舊歷史含電郵）。先把 `main` 合併入去。
2. `tests/accept_ai.gd` 三項未過：005b（對手沉退時不懂急停跳投）、006（無人看管比例沒有逐級下降；情況太少，約需 280 場）、006b（底角空位不傳）。強制執行每個選項量度後，測試的規則是對的，錯在 AI 估值：
   - 對手沉退時投籃實得 1.15 分，AI 估 0.84；底角空位實得 1.42，AI 估 0.90（該次傳球 200 次全部接到，AI 估 86%）。
   - 急停跳投出手時速度約為起步時的 36%，接球投籃約為 0，AI 卻按原速扣分。
   - 高吊一律扣安全值會令 AI-004 由 95 跌至 87，不可行；rc.6 修正高吊後要重新量度傳球成功率才改估值。
3. AI-013 只在默契 2–3 有明顯作用。`ai.habits` 要跨場保存並寫入重播檔；roster 要有 `discipline`；`accept_ai.gd` 放入 `all.sh --long`。
4. KI-26：查阿樂＋Mika＋大廈輸在哪一類回合，改戰術而不是能力值。
5. 改過 sim 或 AI 後重跑 `balance.py` 及 `ai_ladder.py`，再出下一個候選版。L4–L3 只有 60.8%，餘量很小。
6. 等 Owner：rc.5／rc.6 手感（KI-24、KI-25）；「商店」指哪個畫面；幀數顯示的數字（KI-23）。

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
