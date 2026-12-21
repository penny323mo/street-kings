# 11 — 測試與驗收策略

狀態：PROPOSED DESIGN｜版本 0.1｜2026-12-22

## 1. 層級

| 層級 | 對象 | 執行 | 頻率 |
|---|---|---|---|
| Unit | solver、規則、utility、存檔 migration | headless | 每次 commit |
| Integration | 球權轉移、動作取消、場景接線 | headless | 每次 commit |
| Simulation | 投籃、傳球、AI 對 AI | headless，分片並行 | 每次 commit 小量；gate 前完整 |
| Animation | 接觸距離、腳滑、銜接連續性 | 固定鏡頭與數值掃描 | 動作或 rig 改變 |
| Physics | 碰撞、反彈、不變量 | headless＋視覺抽查 | 物理改變 |
| UI | safe area、語言、輸入映射 | 截圖矩陣 | UI 改變 |
| Regression | golden replay、截圖 | CI | 每次 PR |
| Save compatibility | 所有舊版 fixture | headless | 每次 schema 改變 |
| Performance／Device／Long run | 真 iPhone | 人手啟動＋自動記錄 | 每個 milestone |
| Human playtest | 手感、AI、重玩 | 真人 | P1 起每個 phase |

**禁止：** 為取得 PASS 刪除、跳過或放寬測試。改門檻必須走 Change Control 並保留舊結果。

## 2. 重點自動化案例

| Suite | 規模 | 通過標準 |
|---|---|---|
| SIM-SHOT | 距離 × 干擾 × 時機共 45 格，每格 20,000 | 與批准矩陣差 ≤ 2 個百分點 |
| SIM-RIM | 100 萬條隨機近框軌跡 | 無穿管、無 NaN、無重複計分 |
| SIM-PASS | 50,000 次，移動接球、攔截 | 無雙 owner；release gap ≤ 2 cm |
| SIM-RACE | 同 tick 的 block／score／catch／buzzer 全排列 | 結果符合規則表 |
| SIM-REB | 20,000 次六人爭球 | 單一取得者；仲裁無位置偏差 |
| SIM-AI | 每對難度 400 場 | 勝率符合 `08` §10 |
| SIM-SOAK | 連續 1,000 場 | 無死鎖、無無限 possession、記憶體穩定 |
| SIM-REPEAT | AI 行為序列分析 | 任一五步序列 ≤ 15% |
| INT-LIFE | 背景、來電、鎖屏、暫停、恢復 | 狀態一致，無卡鍵 |
| SAVE-FUZZ | 截斷、壞 checksum、舊版本 | 不遺失可恢復存檔 |

統計註：二項分佈在 p=0.5、n=20,000 的標準誤約 0.35 個百分點，足以判斷 2 個百分點差異；400 場勝率的標準誤約 2.5 個百分點。

大型 suite 必須按 seed 範圍分片，令單一分片在開發機約一分鐘內完成；減時間不可減樣本數。

## 3. Evidence system

| 資料 | 內容 | 可重現？ |
|---|---|---|
| Match header | build SHA、engine、平台、data hash、seed、規則 | — |
| Input recording | 每 tick 每人 intent | 同 build、同平台完整重現 |
| Event log | 有序 SimEvent | 是 |
| State snapshot | 每 60 tick 及錯誤時；含 hash | 是 |
| AI decision log | 候選、分項、感知值 | 是 |
| Physics trace | 球每 substep，只限最近 10 秒 | 是 |
| Perf capture | 每幀各階段 ms、記憶體、thermal state | **否**，須真機重測 |
| 截圖、影片 | 視覺及手感證據 | 部分 |

**只可真機驗證：** frame pacing、溫度、觸控延遲、haptic、音訊延遲、Safari 記憶體終止、真實色彩、手指遮擋。

Seed 規則：單一 `match_seed` 以固定常數派生 `shot`、`ai`、`rebound`、`cosmetic` 四條獨立 stream。Cosmetic 不可影響 simulation。

Trace 檔放 `/Volumes/Ext/GameProjects/StreetKings/evidence/<phase>/<date>-<sha>/`，附 `manifest.json`（檔名、SHA-256、裝置、執行命令）；repo 只存摘要及連結。

## 4. 證據等級
- **E1** 自動報告；**E2** 可重播 trace；**E3** 真機量度；**E4** 真人判斷；**E5** 獨立 reviewer 重做。
- 每項需求在 `02` 指明最少等級。作者自述不算證據。

## 5. 裝置矩陣
候選，待 OD-02：最低 iPhone 12（A14）；基準 iPhone 14／15；最新一代一部；iPad 一部；Mac；Windows 一部。至少須有 **Owner 實際持有的一部**，才可以開始 P1 真機 gate。

Web：iPhone Safari（同上述機）、桌面 Safari、Chrome。

## 6. Gameplay acceptance（獨立於測試）
每輪 5–8 名測試者，最少 2 名非籃球遊戲玩家；不事先解說。單輪樣本小，只用來找問題，不作統計結論。

| 項目 | 問法／量度 | 通過 |
|---|---|---|
| 操作回應 | 「角色有沒有聽你話？」1–5 | 中位數 ≥ 4，沒有人 ≤ 2 |
| 動畫自然 | 看 12 段片，含一段參考動作 | 中位數 ≥ 3.5（P1 為 3），掌球無人主動指出穿模 |
| AI 合理 | 每次暫停指出「蠢」行為 | 每場 ≤ 2 次 |
| 可讀性 | 停格 0.5 秒後指出球在哪裏、誰持球 | ≥ 95% |
| 投籃因果 | 射失後說出原因，與 log 對照 | ≥ 70% 相符 |
| **重玩意願** | 完成三場後可自由離開，**無任何獎勵** | ≥ 60% 自願再打一場 |
| 學習曲線 | 第 1 與第 10 場的 good／perfect 比率 | 有上升，且玩家說得出原因 |

重玩意願不合格：回到 P2／P3 修核心，不可以養成內容補救。

## 7. Defect 等級
S0 崩潰、存檔遺失、錯誤計分；S1 阻礙遊玩；S2 明顯品質；S3 輕微。Phase 出口：S0＝0、S1＝0、S2 必須由 Owner 逐項接受。
