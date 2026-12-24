# 工作交接

## 2026-12-24 14:35 — 現在的情況
- **已上線：** 籃球 rc.34（CR-054，網絡差也載入到），main `ba67d7e`，build `28a5480e38c4f645`。起因是 Owner 在手機 4G 停在載入畫面。兩個網址以每秒 5 Mbit 模擬各開兩次：第一次 48 秒，第二次 3 至 4 秒；舊連結 21 條 ×2 = 42 PASS；模擬觸控試玩 60.9 fps、沒有錯誤。完整測試在發佈後補跑：68 項，67 項合格，`sim3` 因電腦太忙超時，單獨重跑合格。**未在 iPhone 4G 上量度。**
- rc.33（CR-053，傳球對象標記、腳步）同日 13:50 上線：完整測試合格，舊連結 40 PASS。
- **準備發佈：** `feat/rc35`：球場和地圖檔案縮小一半（STG3），下載由 26.0 減到 22.8 MB。三個球場已試玩和看過畫面；等完整測試。
- **已上線（獨立網址）：** 足球和自由探索 `1.1.0-alpha.6`，`a6697a9`，分支 `feat/football-kits`（下一步把 `feat/football` 快轉到這裏）。內容：自由探索、隊衫、傳球對象標記、六種入球慶祝、六個大招外觀、球場檔案減半（素材 21.5 MB，上限 25 MB）、新載入方式。
- 足球完整測試（alpha.4）：80 項有 6 項不合格。`arc` 單獨重跑合格（電腦太忙）；`web` 是測試途中換了網站，未在足球分支重跑；`assets` 已在 alpha.6 修正；`sim3` 超時，未在足球分支重跑；`fbhuman3`、`fbplay` 是真問題（KI-83）。alpha.6 只跑了相關的測試，未跑完整測試。
- **四個代理進行中**，各自 worktree，只在本機 commit，由主線檢查後合併：`wt-fb-sim`（KI-83、AI 用花式、大招）、`wt-fb-view`（犯規離場和被騙的動作、跳腳）、`wt-fb-stage`（氹仔中央公園）、`wt-fb-world`（`7d36d3f` 已封好街尾和換巴士，但 1,328 個視角有 150 個超過 220,000 個三角形，減輕後才合併）。
- `accept_ai`（rc.29）：REQ-AI-006 不合格，第三級 34 次對第四級 38 次，屬 KI-72。KI-82 未加量。

更新：2026-12-24｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.0.0-rc.34`

## 必守：發佈前先自己玩
`docs/24-QUALITY-PLAN.md` 的發佈閘每一版都要做：手機尺寸、真觸控（手指編號用負數）、每個模式、逐格看改過的動作。rc.8 的這個步驟捉到四個當時自動測試沒有涵蓋的問題（現已加入測試，步數文字除外）：持球者走出畫面、連招字樣重疊、單人時有兩個沒有用的按鈕、教學步數寫錯。

## 下一個可執行動作
1. **rc.31**（CR-051）於 2026-12-24 約 12:00 上線。輕量身體 `game/fb/view/fb_lod.gd` 由兩種運動共用；角色模型改動後執行 `tests/fb_make_lods.gd`。空氣感在 `env.gdshader`，每個球場的數值在 `stage.gd` 的 `COURTS`。
   **兩軌**：足球、澳門地圖和自由探索（Amendment 004、ADR-017、SPEC-FB-001）在分支 `feat/football`（`../wt-fb`），四個 agent 的工作區是 `../wt-fb-sim`、`../wt-fb-view`、`../wt-fb-stage`、`../wt-fb-world`（本機分支 `fb/*`，由主線檢查後才合併和推送）。rc.29（CR-049：運球換手 `ball_play.gd` 的 `hand_for`；`tests/dribble_hand.gd`）於 2026-12-24 09:44 上線，平衡未量度。足球已經可以在本機玩：`SK_BUILDS=<另一個資料夾> python3 tools/build.py web football`，不可寫入 `../builds/site`。足球的畫面層在 `game/fb/app/fb_match.gd` 和 `game/fb/ui/`。
   rc.28（CR-048：假投籃 `ball_play.gd`、起步 `gait.gd` 的 `quick`、腳速上限 `_clear`、急停 `stepper.gd` 的 `halt`）於 2026-12-24 09:14 上線，平衡未量度。rc.27（CR-047：擺腿的軌跡和腳速上限 `gait.gd`、手肘和小腿的轉速上限 `joints.gd`、頭頂傳球站直、抄截伸向真正的球 `_poke`；`tests/hands_feet.gd`）於 08:12 上線，`accept_ai` 全部合格；難度階梯因電腦太忙而超時，沒有結果。rc.26（CR-046：球不穿過人 `ball_path.gd`、拋球規則、停波後企直、扣籃落點、細微修正只用小力；`tests/ball_body.gd`）於 06:50 上線，平衡 19 組和難度 4 組全部合格。rc.25（CR-045：投籃壓腕、下墜時收手、落地全腳掌踏實、雙腿的活動範圍 `_legs`；`tests/arms.gd`）於 05:40 上線，平衡 19 組和難度 4 組全部合格。rc.24（CR-044：騰空時身體不再憑空轉身，`player_sim.gd` 的 `AIR_TURN`、`swing`；籃板收在下巴前；落地；`tests/airborne.gd`）。rc.23（CR-043：介面由一張小圖畫出，`game/ui/ink.gd`；球員標記跟隨畫出來的頭；貼身讓位），rc.22 是 CR-042（按鍵透視、起步和轉向的站姿），rc.21 是 CR-041（傳球的手臂和急停），rc.20 是 CR-040（側滑步、斜行和後退，`slide.gd`），rc.19 是 CR-039（電腦球員不再急推急煞）。腳步分三套：`stepper.gd`（站立、慢行）、`gait.gd`（向前跑）、`slide.gd`（其他方向）。下一步見 `next-actions.md` 的次序。`../wt-13` 是下一版的 worktree。Owner 指示：改好先上線，長時間量度在上線後做（`docs/24` 發佈閘）。
   - 球場來自真實地點：`tools/pipeline/tapseac.py`（塔石）、`saivan.py`（西灣湖）、`guia.py`（松山）；改場景先看 CR-030 的史料表，不可加虛構招牌或地畫。
   - 改場景後執行 `PY=<有 numpy、Pillow 的 python> tools/pipeline/court.sh macau harbor rooftop`：建造，再剔走沒有鏡頭看得到的三角形（CR-033）。只執行 `env.py` 會超出三角形上限，`tests/spectacle.gd` 會失敗。
   - 球員由 `tools/pipeline/build_chars.py <id>` 建造，鞋和滾邊在 `gear.py`；改後要 `--import`、`tests/assets.py --write`、`tests/gear.py`，並看近鏡圖。每人上限 14,000 個三角形。
   - 介面每格重畫的圖形要用 `Ink`（`disc`、`ring`、`plate`），不可用引擎的 `draw_circle`、`draw_arc`、`draw_colored_polygon`：每次都會重建 mesh。`tests/ink.gd` 會檢查。
   - 會動的物件（`live.gdshader`）：時間只可以乘常數，見 KI-53；改完要跑 `tests/shot_live.gd`。
2. 改過 sim 或 AI 後，以凍結副本重跑 `balance.py matches=600`、`ai_ladder.py matches=800 near`、`accept_ai.py matches=2000`（合共約 15–20 分鐘）；`accept_ai.py` 會用環境變數 `GODOT`。改過傳球、干擾或防守跑動，要重新核對 `docs/08` §3.1 的擬合。
3. 等 Owner：物理動作、模型（場景、觀眾、球員裝備）、阿樂大招是否滿意；三個球場像不像真的、橫線是否消失、手感及 A20 手機幀率（KI-29）；「商店」指哪個畫面；120 FPS 要原生 App（KI-31）。
4. 舊分支 `swarm/ai`（`../wt-ai`）**不可推送**（舊歷史含電郵）。改 `roster.gd` 能力後先跑 `balance.py matches=300 what=line`。

## 現況
可由頭玩到尾的離線 3v3：六名角色加自創球員、三個球場、教學、練習、快速比賽（1／2／3 人）、街頭之路十二關、守擂、成長、默契、戰術、挑戰、紀錄、賽後拆解、重播。鍵盤、手掣、觸控。Web 及 macOS 可建置及執行。

## 指令
- 測試 `tests/all.sh`（`--long` 為發行前）；建置 `python3 tools/build.py web macos`；本機試玩 Web：在 `../builds/site` 執行 `python3 -m http.server 8766`。
- 改 UI 文字後：`tools/pipeline/fonts.py`，然後 `python3 tests/assets.py --write`。
- 錄影 `tools/record.gd`；圖示 `tools/pipeline/icon.py`。

## 下一個可執行動作
見 `next-actions.md`。驗證狀態見 `docs/23-VERIFICATION-STATUS.md`，缺陷見 `known-issues.md`。

## 工作副本
`../wt-13` 供下一版使用；本機分支 `wip/gait` 是 CR-037 的舊草稿，已被 rc.18 取代。`../wt-sim`、`../wt-feel` 已移除；`../wt-ai`（`swarm/ai`）保留在本機，不可推送。

匯報規則見 `docs/governance/AMENDMENT-003-PROGRESS-REPORTING.md`；上次及下次時間在 `state/progress.json`。

## 環境限制
沒有 Xcode、簽署、實體 iPhone、真人測試者。這些項目一律 PENDING，不可用桌面結果代替。
