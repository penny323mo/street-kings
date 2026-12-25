# 工作交接

## 2026-12-25 19:12 — 現在的情況
- **已上線：`1.1.0-alpha.16`**，main `a0573ce`，build `dcf06be7cfe30e2d`。籃球、街頭足球、自由探索、鬥射（CR-066）、投籃鍵輕點是假動作（CR-068）在同一個遊戲。GitHub Pages、Vercel 主網址和足球網址都是同一版（CR-067）。
- **測試：** 完整測試在 `c30b933`：113 PASS、1 FAIL（`combo`，53 分鐘）。該項以按 5 格代表射球，與 CR-068 相反；改為按住後單獨重跑 22／22（`044ec18`）。遊戲程式其後沒有改動；**沒有再跑一次完整測試。**
- **上線後核對：** 三個網址版本正確；舊連結 31 條 ×2 = 62 PASS；以每秒 8 Mbit 模擬，第一次 24.5 秒（19.2 MB）、第二次 2.8 秒；足球和投籃鍵觸控試玩 60.6、60.9 fps，沒有錯誤（這部 Mac）。**未在 iPhone 上量度。**
- **足球未達標：** 運算量是籃球的 2.04 倍；最高兩級難度分不開（KI-87）；200 場、陣容和難度的正式驗收未跑。所以是 alpha，不是 beta。
- **下一版 alpha.17 的兩條分支（未做完整測試）：**
  - `feat/bite`（`33d4dd5`，`wt-41`）：CR-069，電腦防守者會被假動作騙到。要重新量度陣容平衡和難度階梯。
  - `fb/view`（`wt-fb-view`）：鞋底檢查只看外殼的點，足球運算量 2.04 → 1.53 倍；CR-070，腳掌在一格內反轉（KI-89），未提交。
- **三個代理仍然停下**：`wt-fb-sim` 4 個未提交檔案（未驗證，不可合併）、`wt-fb-world` 7 個、`wt-fb-view` 由主線接手。
- **磁碟規則：** 超過 100 MB 的暫存只可放 `/Volumes/Ext/agent-tmp/StreetKings/`；舊暫存已搬到 `archive-20261225/`。
- **下一步：** 完成 CR-070 → 合併兩條分支 → 平衡量度（受保護時段以外）→ 完整測試 → alpha.17。

## 2026-12-25 17:40 — 現在的情況
- **已上線：** 籃球 rc.43（CR-065 自己定街場規則：進攻時限、入波繼續攻、要贏兩分、加時先得四分），main `1c9fd2e`，build `36720b456972a23a`。完整測試在 `24c00df`：76 PASS、0 FAIL（四項同時、低優先次序，46 分鐘）。上線後核對：兩個網址版本正確；舊連結 30 條 ×2 = 60 PASS；以每秒 8 Mbit 模擬，第一次 23.7 秒、第二次 2.5 秒；由規則畫面到開賽的觸控試玩沒有錯誤。**未在 iPhone 上量度。**
- **rc.44 完整測試中**（`feat/rc44`，工作樹 `wt-41`，`e6c75d5`，`SK_BUILDS=../builds/rc44`）：新玩法「鬥射」：五個波架、四十五秒、三名對手先射。規格在該分支的 `docs/change-requests/`。測試期間不要改 `wt-41`。通過後按 rc.43 的步驟發佈。
- **足球分支** `feat/football-kits`（`2b51de3`，已推送）= alpha.16 準備中：已併入 rc.42、rc.43、街坊和故事、空門射門、封阻只計一次、防守者會主動搶企定不動的人。未跑完整測試。
- **足球效能未達標：** 每格運算量是籃球的 2.04 倍（標準是不高於籃球，`tests/fb_perf.gd`，只比較同一部 Mac 上的比例）。交 `wt-fb-view`，未開始改動。
- **三個代理於約 17:15 停下**（`wt-fb-sim`、`wt-fb-world`、`wt-fb-view`），進度都在各自工作樹：`wt-fb-sim` 有 4 個未提交的檔案（難度和用腳規則，**未驗證，不可合併**）；`wt-fb-world` 有 7 個（放鬆企姿已完成測試準備提交、換行規則進行中）；`wt-fb-view` 只讀完程式。20:10 之後可以繼續。
- **下一步：** 發佈 rc.44 → 代理續工 → 足球完整測試（與籃球的不可同時）→ alpha.16 → 足球驗收 `tests/fb_accept.py`（約 3 小時，要在 12-26 15:00 前完成，否則改在受保護時段以外的早上）。

## 2026-12-25 16:35 — Owner 指令：共用主機資源規則（先讀）
- **[AMENDMENT-005](../docs/governance/AMENDMENT-005-SHARED-MAC.md) 即時生效。** 開工先執行 `tools/gate_install.sh --check`。所有 Godot 都經過閘：nice 19、background、全項目最多 4 個、自動排隊；主機忙時自動降至 1–2 個。
- **2026-12-26 至 28，每日 15:00 至翌日 06:00：** 不做大型模擬、完整測試、重型量度；閘和 `tests/all.sh` 會以 exit 75 拒絕。最後一段在 12-29 06:00 完結。瀏覽器試玩一次一個。
- 完整測試由一次 14 項改為 4 項，會比以前慢；`ms`、`fps` 在低優先次序下量度，不可與之前比較。
- 原 Godot app 搬到 `../tools/godot/real/`，沒有修改。**不要在 app 內改名**：macOS 會終止它，而當時的 `gdcheck.sh` 把沒有輸出當成 PASS（已修正）。
- **rc.43：** `9f3bf04` 的完整測試 75 PASS、1 FAIL（`accept_sim`：沒有進攻時限時，完場前最後一攻的時鐘設成 14 秒，標準是 12 秒）。已改為 12 秒，相關測試通過，要再跑一次完整測試才發佈。
- **代理：** `wt-fb-world` 完成（`022f56a`，六個地方 13 個街坊、12 個故事，未合併，合併後要 `--import` 和 `tests/assets.py --write`）。`wt-fb-sim` 的 `de9f34c` 可以合併（空門帶球入球率 10/40 → 40/40）；難度、重複封阻、對手企定仍在做。
- rc.42 舊連結檢查：第一次 57 PASS、1 FAIL（當時平均負載 45）；逐條重跑 29 條 ×2 = 58 PASS、0 FAIL。是主機過忙，不是遊戲問題。

## 2026-12-25 16:17 — 現在的情況
- **已上線：** 籃球 rc.42（CR-063 第二部分：松山樹坡和大樓、觀音像近處榕樹和地面），main `a016305`，build `74ec068c86e7023e`。完整測試在 `66ebb12`：72 PASS、0 FAIL；兩個球場觸控試玩 60.7、60.8 fps。
- rc.41（CR-064 先入場，其他球場之後補）同日上線：進入主選單前下載 19.0 MB。以每秒 8 Mbit 模擬，第一次 26.4 秒（GitHub Pages）和 24.3 秒（Vercel），第二次 2.2 和 2.9 秒；28 條舊連結 ×2 = 56 PASS。**未在 iPhone 4G 上量度。**
- **已上線（獨立網址）：** 足球 `1.1.0-alpha.15`，`94262ac`，build `811736bb7aaeb6eb`：入球重播和慶祝、一按跳過（足球分支的「關鍵時刻」改動）；球場和街道改為進入選單後才下載（主選單前 19.3 MB，之前約 32 MB）。完整測試 106 PASS、0 FAIL；`world_weight` 和 `world_horizon` 七個地點全部 PASS。
- **更正：** alpha.14 或之前，足球完整測試的 `web` 和 `loader` 兩項讀取共用的 `../builds/site`，測到的是籃球網站。由 alpha.15 起設定 `SK_BUILDS` 後，紀錄和受測網頁都用足球自己的資料夾。足球的觸控試玩一直是用足球網站，不受影響。
- **rc.43 測試中**（`feat/rc43`，工作樹 `wt-14`，`9f3bf04`）：自己定街場規則（進攻時限、入波繼續攻、要贏兩分、加時先得四分）。標準規則的 36 場比賽與改動前相同。
- **代理：** `wt-fb-view`、`wt-fb-stage` 已完成並全部併入。`wt-fb-sim` 進行中：`0d10daa` **不可合併**，正處理一對一難度（KI-87）、一次封阻重複計算、部分起腳用錯腳、對手不搶企定的持球者。`wt-fb-world` 進行中：塔石以外六個地方的街坊和故事。
- **下一步：** rc.43 上線；把 rc.42、rc.43 併入足球分支；合併兩個代理的工作後，量度足球驗收（200 場、15 種陣容、難度階梯、效能比較），全部合格才可以升為 beta。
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

更新：2026-12-25｜框架：Amendment 002（自主連續執行）｜分支：`main`｜版本 `1.1.0-alpha.16`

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
