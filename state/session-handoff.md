# 工作交接

## 2026-12-25 15:35 — 現在的情況
- 2026-12-24 22:42 至 2026-12-25 15:19 開發停頓，其後恢復；沒有遺失工作。
- **已上線：** 籃球 rc.40（CR-063 路環、西灣湖、觀音像背後的山和樹改圓），main `aecd28f`，build `fd08f076d3bf69c0`。完整測試在 `b6a785a`：70 PASS、0 FAIL。
- **已上線（獨立網址）：** 足球 `1.1.0-alpha.14`，`7f0fa36`，build `fe9cf4d9bfb168a7`：技巧訓練四項、一對一、七個地點可以走。完整測試 103 PASS、0 FAIL；`world_weight` 七個地點 PASS；`world_horizon` 七個地點 0 個缺口。
- **rc.41 測試中**（`feat/rc41`，工作樹 `wt-41`，`e323181`）：先入場，其他球場之後補。進入主選單前由約 24.7 MB 減到 19.3 MB。`tools/packs.py` 拆包，`web_shell.html` 背景下載，`game/app/packs.gd` 載入；球場清單在 `packs.py` 和 `packs.gd` 兩處，測試會核對。
- **下一步：** rc.41 上線後，把同一做法併入足球分支（足球場和街景另成包），解除 25 MB 限制的壓力。
- **四個代理：** `wt-fb-sim` `0d10daa` **不可合併**（`fb_match` 第三級每場 3.3 球，要求 4 至 9 球；一對一難度未解決，KI-87）；`wt-fb-view`（關鍵時刻的畫面）；`wt-fb-stage`（觀音像榕樹、松山、KI-88）；`wt-fb-world`（塔石以外六個地方的街坊和故事）。
- **發佈後一定要讀回兩個網址的 `version.json`。** 匯入素材偶爾崩潰（exit 139），發佈程式現在會重試最多三次。
- **配件的做法：** 頭帶、頭巾、護腕是模型（`tools/pipeline/wear.py` → `chars/wear.bin`）；手臂套和小腿套由 `toon.gdshader` 按 UV2 在皮膚上換色。身體模型改動後要重跑 `wear.py`；潮生只剩 4 個三角形（13,996／14,000）。

## 2026-12-24 20:59
- **已上線：** 籃球 rc.37（CR-058 觀音像海濱球場，八星開放；CR-055 AWAY-06 名牌貼在畫面最邊；CR-057 存檔保留日後版本的資料），main `c48cbe7`，build `e483d94a82a6afca`。
- rc.37 測試：完整測試在 `92bc820` 跑，67 PASS、2 FAIL。兩項都已處理並單獨重跑通過（`ded8627`）：`world_text` 是真問題，英文鎖場提示闊了 5 個單位，已縮短；`loader` 是測試方法問題，同時開幾個分頁時瀏覽器將看不見的分頁減速，改為每項一個獨立視窗並檢查頁面可見，標準（1.5 秒）不變，結果 245 ms。**修正後沒有再跑一次完整測試。** 四個球場各作一次觸控試玩，60.6–61.0 fps（這部 Mac）。上線後核對：兩個網址版本正確；以每秒 8 Mbit 模擬，第一次 30.0 秒（23.4 MB）、第二次 2.7 秒；舊連結 24 條 ×2 = 48 PASS。**未在 iPhone 4G 上量度。**
- **已上線（獨立網址）：** 足球和自由探索 `1.1.0-alpha.12`，`daf6ec5`，build `44651059eec1e0d1`，分支 `feat/football-kits`。新增：地區聯賽、足球能力成長、12 項挑戰、紀錄（CR-057，`game/fb/app/fb_career.gd`）、觀音像籃球場、入球鏡頭保留入球者、大招特效完整顯示。足球和聯賽觸控試玩 60.4–60.6 fps，沒有錯誤。完整測試進行中。
- alpha.11 完整測試 88 PASS、2 FAIL：`fbmoodsb`（一格腳速過快，alpha.12 已修正）、`sim3`（電腦過忙超時，單獨重跑通過；時限已改為與整套相同）。
- **KI-82 關閉：** 2,400 場新 seed，阿樂＋Mika＋阿寶 43.0% ±2.0（標準 42–58%），能力沒有改動；仍是最弱組合。
- **素材總量：** 足球分支 24.8 MB，上限 25 MB。加新場之前要先縮小其他檔案，不可放寬上限。
- **四個代理進行中**，各自 worktree，只在本機 commit，由主線檢查後合併：`wt-fb-sim`（KI-85、入球數、大招平衡、阿寶從不出大招）、`wt-fb-view`（兩個觸球距離；入球、搶截和中柱的畫面）、`wt-fb-stage`（籃球第五個球場：路環市政球場，16 星，研究和第一版已完成）、`wt-fb-world`（每個球場都可以走，巴士站連接）。

更新：2026-12-24｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.0.0-rc.40`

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
