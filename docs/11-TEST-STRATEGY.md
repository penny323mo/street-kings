# 11 — 測試與驗收策略

狀態：PROPOSED DESIGN｜版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22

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
| SIM-SHOT | `07` §5 的 45 格，每格 20,000；P1 只驗收 c=0 的 15 格，其餘 30 格在 P2-T10 | 與**事前批准**矩陣差 ≤ 2 個百分點；不可由輸出倒推目標 |
| SIM-SCORE+ | `07` §4 全部正例，加 mutation | 合法入球各計剛好一次且分值正確；`07` §4 列出的全部 mutant 被攔截 |
| SIM-RATE | 同一輸入以 60／120／240／480 Hz 執行，≥ 4,000 球，加第 309 球固定案例 | 計分次數及分值完全相同；shortcut 與完整 solver 一致 |
| SIM-CLOCK | `07` §4 pending shot 全部案例，加同 TOI 組合，以全部輸入排列執行 | 與固定預期相同；5 秒 watchdog 有觸發案例 |
| SIM-QUEUE | `09` §2.1 十個案例 | 每次按鍵有一個即時回應及一個最終結果 |
| SIM-TIMING | 帶時間戳輸入 × 30／60／120 FPS | 判級 100% 相同，包括 ±25、±66 ms 邊界 |
| SIM-PACING | 60／30 FPS × 60／120 Hz 四種組合，合成 frame 序列 27 組 | 與 `12` §3 預期相同 |
| SIM-RIM | 100 萬條隨機近框軌跡，至 25 m/s，另有中心、擦框、板框同時、由底穿上 | 穿透 ≤ 0.1 mm、無非法穿越、無 NaN、無重複計分 |
| SIM-PASS | 50,000 次；P1 以傳球台架的腳本接球者（固定、移動、伸手攔截）執行，P3 以真 AI 重做 | 無雙 owner；`release_gap` P99 ≤ 2 cm；固定空位接球成功 ≥ 97% |
| SIM-RACE | 同 tick 的 block／score／catch／buzzer／goaltend 全排列；TOI 不同及相同各一組 | 結果符合 `07` §4 優先表 |
| SIM-REB | 20,000 次六人爭球 | 單一取得者；仲裁無位置偏差 |
| SIM-AI | 每對難度 400 場 | 勝率符合 `08` §10 |
| SIM-SOAK | 連續 1,000 場 | 無死鎖、無無限 possession、記憶體穩定 |
| SIM-REPEAT | AI 行為序列分析 | 任一五步序列 ≤ 15% |
| INT-LIFE | 背景、來電、鎖屏、暫停、恢復 | 狀態一致，無卡鍵 |
| SAVE-FUZZ | 截斷、壞 checksum、舊版本 | 不遺失可恢復存檔 |

統計註：二項分佈在 p=0.5、n=20,000 的標準誤約 0.35 個百分點，足以判斷 2 個百分點差異；400 場勝率的標準誤約 2.5 個百分點。

**檢查程式本身的要求：** 任何 FAIL 必須令程序以非 0 exit code 結束；只印 FAIL 而 exit 0 視為無效測試。總跑腳本同時核對 exit code 與輸出文字。每個檢查器須有至少一個植入缺陷證明會拒絕，而且植入前的基線必須先通過。

**Seed 分離：** 校準用 seed 與驗收用 seed 不可重複；不可用校準樣本報告驗收成績。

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
- 要求 E3 的項目沒有真機證據時，狀態只可以是 PENDING；Mac、Simulator、桌面瀏覽器或作者說明都不能代替，亦不可用 conditional pass 繞過。
- 每個自動 suite 必須同時有「應成功」及「應失敗」案例；只靠拒絕或不輸出而通過的 suite 無效。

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
