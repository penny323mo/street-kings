# Change Requests — Phase 0 R1、R2

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](../governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

日期 2026-12-22｜全部狀態：**PROPOSED，待獨立覆審及 Owner（OD-17）**。按 `docs/13` §3。v0.1 原文保存在 commit `0e17d9d`／tag `phase0-submitted-v0.1`；目前沒有任何遊戲測試證據因此失效。

| CR | 改動 | 受影響 REQ／TC | 替代方案 | 代價 | 標準變化 |
|---|---|---|---|---|---|
| CR-001 | Torus 中心線 0.234 m；TOI 碰撞；入樽偏移 0.12 → 0.08 m，加速度及高度條件 | PHYS-001、002，ANIM-008 | 保留 0.225 中心線並把內徑寫成 0.216：會令框變細 | 每 substep 迭代次數不固定 | 收緊 |
| CR-002 | 計分正例、mutation、事件優先表、寫入權責 | PHYS-003、004、008 | 只加正例：仍有權責重疊 | 測試數量增加 | 收緊 |
| CR-003 | 跨 clip 運球時間線；單一 COR 0.78；四項誤差定義；骨盆殘差 5 cm | PHYS-005、010，ANIM-003、005 | 用力拍令球 16 ticks 回手：接球速度過高 | 換手最快約 27 ticks | release 最大值 8 → 4 cm；骨盆統一取較嚴的 5 cm，但改為扣除 root 位移 |
| CR-004 | 上籃 32＋8、入樽 30＋10＋6 的成功及失敗案例 | ANIM-007、008 | — | 要預先標註起點 | 收緊 |
| CR-005 | Pacing 改以顯示週期、late frame 及 hitch ratio 計 | PERF-001、WEB-002 | 把 33 ms 改成 34 ms：不能處理 120 Hz 及背景 | 需 presentation 時戳 | 原生不變；修正 30 FPS 的錯誤判定，30 FPS 本身仍 PENDING |
| CR-006 | 事件時間戳、多 FPS 判級、真機誤差 P95 ≤ 4 ms | INPUT-003 | 放寬 ±25 ms：拒絕 | 可能需要 iOS plugin（OD-20） | 收緊 |
| CR-007 | 45 格目標矩陣，15 格 P1、30 格 P2；σ 校準表 | PHYS-006 | 由模型輸出倒推：禁止 | P1 須重新校準投籃 | 新增具體目標 |
| CR-008 | T19–T23；依賴矩陣；P1 傳球台架；T22 獨立審核 | QA-002、005，PHYS-004、007 | 把工作藏在原 task 內：責任不清 | 19 → 24 tasks | 收緊 |
| CR-009 | 備份分 A 實體、B 異地，加 interlock | SAVE-005 | 維持「二選一」 | P4 前多一項備份 | 收緊 |
| CR-010 | 反應範圍下限 200 ms；條件式進攻籃板；觸框前不可讀預測；場景重算 | AI-002、004 | 刪去 200 ms 下限：拒絕 | L4／L5 平均略高 | 矛盾消除 |
| CR-011 | Repo 永久 private；Owner 親手發布（ADR-010 A1） | GOV-001、WEB-004 | 轉 public 或升級 Enterprise：拒絕／不成比例 | 沒有平台一按審批 | 收緊 |
| CR-012 | `artifact_digest`＋`build_uid` | WEB-003、005 | 只用 SHA：同 SHA 重建會撞 | Loader 要核對 hash | 收緊 |
| CR-013 | P1 工時 46／92／232 h；方案 C 標明未計項 | —（`13` §8、`10` §6） | 維持 28／40／70 | 日曆延長 | 估算修正 |
| CR-014 | AN-03 條款分層；Mixamo 維持不用 | ART-006 | — | 下載後仍要核對包內條款 | 不變 |

## R2 新增
R1 原文保存在 commit `736e7ed`。以下同樣全部 **PROPOSED**。

| CR | 改動 | 受影響 REQ／TC | 替代方案 | 代價 | 標準變化 |
|---|---|---|---|---|---|
| CR-015 | Armed 以真正越過時刻判定；所有路徑共用計分函式；由底穿上後鎖定至死球；`armed` 只由 Scoring 寫入 | PHYS-001、003 | 放寬 0.12 m 或只提高頻率：前者被禁止，後者只減少漏判 | 每段多解兩條二次方程 | 收緊；命中率數字改變是因為修正漏判 |
| CR-016 | Pending shot：到時後等待結果；BLOCK 必經 `BLOCKED`；加入 RELEASE、RIM、BOARD 次序及缺少的狀態轉換 | PHYS-003、004、008，CORE-003 | 保留「未觸框即違例」：會取消合法空心球 | 案例增加 | 修正錯誤規則 |
| CR-017 | 運動檢查加入起步、停定、減速、轉向及身體距離；場景一、二、三重定時 | AI-002、004 | 提高速度或加速度上限：拒絕 | 場景較慢 | 收緊 |
| CR-018 | Pacing 以 m 定義 P95／P99，涵蓋 120 Hz；VRR 附原始時戳；4 ms 驗收分兩段並列誤差預算 | PERF-001、INPUT-003 | 只用 60 Hz 定義 | 需要 ≥ 960 fps 相機或觸頭裝置，否則 PENDING | 120 Hz 較嚴，其餘不變 |
| CR-019 | Queued intent；stick 落指區由 40% 改為 27.5% | INPUT-002、004 | 把 buffer 加長至 25 ticks：會令其他動作執行過期輸入 | P1-T10 工作增加；INPUT-004 提前一部分到 P1，依賴由 CORE-007 改為 INPUT-001 | 收緊 |
| CR-020 | S(70)=1 標準化；每個距離獨立校準曲線；校準與驗證 seed 分離；T21 依賴 T12、T13；CP-1 六 clip 試驗；備份方案可選 | PHYS-006、SAVE-005，P1-T02、T21 | — | T02 工作增加 | 45 格目標不變。備份：較 CR-009 多了選項，**較 v0.1 原文沒有降低**；是否強制另一實體 SSD 由 OD-08 決定 |
| CR-021 | [角色個性、四連招、餵波、運球手感](CR-021-IDENTITY.md)（狀態：已實作） | CORE-004、ANIM-003、AI-005 | 只改能力數字：量度證明不可行 | 能力表及平衡重做 | 平衡 42–58%、腳滑及關節標準不變；新增四連招及運球手部測試 |
| CR-022 | [三人配合與節奏](CR-022-TEAM-PLAY-AND-RHYTHM.md)（狀態：已實作） | AI-002、004、005、006，CORE-004、007 | 只加快出手或隨機傳球：不能解決錯估 | AI 數值重做，要重跑平衡及分級 | 原有標準不變；新增「不可預知傳球去向」及開波時間 |
| CR-023 | [接球即射要有真空位](CR-023-OPEN-LOOKS.md)（狀態：已實作） | AI-003、004、006 | 直接減弱干擾曲線：會連持球射球一齊變易 | 無球防守跑動、六人能力、`GUARDS` 擬合 | 新增 `tests/open_looks.gd`；原有標準不變 |
| CR-024 | [守籃者守得住籃框；腋下](CR-024-RIM-PROTECTION.md)（狀態：已實作） | AI-005、ART | 加「急停中距離」：量度後不值得 | 協防站位、六名角色權重、L3 等級值 | 新增 005c 及腋下檢查；原有標準不變 |
| CR-025 | [騰空要有重量；練習場不停波](CR-025-WEIGHT-AND-FREE-COURT.md)（狀態：已實作） | CORE、ANIM、UI | 只調低跳躍高度：治標，抬身體的錯仍在 | 起跳、接球高度、練習規則、兩名角色能力 | 新增 `physics`、`free_court` 測試；原有標準不變 |
| CR-026 | [先有真籃球，再有街頭味](CR-026-REAL-BASKETBALL-STREET-STYLE.md)（狀態：已實作） | CORE、PHYS、ANIM、AI、INPUT | 令「完美」也會射失：與 CR-020 衝突，改為能力決定時間窗 | 命中率、封阻、身體對抗、終結動作、大招、擋拆操作、能力 | 新增 `realism` 測試；原有標準不變 |
| CR-027 | [每個姿勢都要是人體做得到的](CR-027-HUMAN-JOINTS.md)（狀態：已實作） | ANIM | 逐個動作修補：根源相同，會重複出現 | 新增 `joints.gd`；上籃持球、偷波、落地、跟進動作 | 新增 `anatomy` 測試；原有標準不變 |
| CR-028 | [全面大升級：球場、籃架、特效、傳接射封、玩法](CR-028-BIG-UPGRADE.md)（狀態：已實作） | ART、FX、CORE、ANIM、AI、UI | 只換貼圖：動作和玩法沒有變，玩起來一樣 | 球場、籃架及籃網、特效、傳接封及終結動作、氣勢、街頭規則 | 新增 `spectacle`、`plays` 測試；原有標準不變 |
| CR-029 | [一場波的起承轉合：場長、賽點、自動跟人、鏡頭](CR-029-MATCH-ARC.md)（狀態：已實作，Owner 驗收 PENDING） | CORE、AI、INPUT、UI、CAM | 只把 11 分改為 21 分：強隊贏得太穩，難度階梯超標 | 場長、五級 AI 參數、隊友等級、防守掣、賽點及絕殺、完場重播、鏡頭 | 新增 `arc` 測試；難度階梯同時檢查 11 分及 21 分，上限不變 |
| CR-030 | [三個球場：由澳門真實地點重新設計](CR-030-TAP-SEAC.md)（狀態：已實作，Owner 驗收 PENDING） | ART、FX、UI | 只刪地畫、保留拼湊街景：仍然不像任何真實地方 | 三個球場的地面、全部場景、名稱及籃架配色，四個生涯關名 | `court_tex.py` 建置檢查；`spectacle` 加入 T3；取代 CR-028 的地畫及所有跑馬燈 |
| CR-031 | [場邊觀眾重做](CR-031-CROWD.md)（狀態：已實作，Owner 觀感 PENDING） | ART | 只加細舊模型的格網：面數上升，衫腳仍然爛開、仍然沒有五官 | 全部觀眾、電單車騎士 | `spectacle` 加入身體完整性檢查；取代 CR-028 的觀眾模型 |
| CR-032 | [重播鏡頭會避開擋路的人](CR-032-REPLAY-CAMERA.md)（狀態：已實作，Owner 觀感 PENDING） | CAM、UI | 播放中途切換角度：畫面跳動，看不清動作 | 重播的起始角度及高度 | `arc` 加入 R1、R2 |
| CR-033 | [球場的第四面、大招特寫、天空接縫](CR-033-FOURTH-SIDE.md)（狀態：已實作，Owner 觀感 PENDING） | ART、CAM、PERF | 剔走三角形後出現破洞；窄畫面時圍牆擋住比賽 | 特寫鏡頭、三個球場的網格 | `spectacle` 加入 R1 至 R6 |
| CR-034 | [全部 3D 模型用程式重造](CR-034-MODELS.md)（狀態：已實作，rc.15 開發版） | ART、PERF | 三角形增加拖慢慢機；色調走樣（Owner 已滿意塔石的色調） | 三個球場的網格、`.stg` 格式、觀眾 shader | `spectacle` 的人體檢查改用 M1、M2；三角形上限改為 M6 |
| CR-035 | [身體跟加速度郁、貼身不重疊、大樓圓角、殘影必跌、籃底不拖延](CR-035-BODY-DYNAMICS.md)（狀態：開發中，rc.15） | ANIM-003、CORE-004、ART、AI-014 | 只換動畫片段：不能回應角色本身的加速度 | 命中率表重新校準；平衡及難度要重新量度 | 原有標準不變；新增 W1–W9、B1–B2、P1–P3、AI-014 |
| CR-036 | [球員的鞋和球衣](CR-036-PLAYER-GEAR.md)（狀態：已實作，rc.16，待 Owner 確認） | ART | 只改貼圖：輪廓仍然是楔形，布料仍然沒有厚度 | 六名角色的網格及貼圖；`toon.gdshader` 背面調暗 | 新增 `tests/gear.py`（G1–G3、G6、G7），原有標準不變 |
| CR-037 | [腳步：站立、慢行、跑步](CR-037-STEPS.md)（狀態：已實作，rc.18，待 Owner 確認） | ANIM-003 | 重新錄製片段：不能配合每一種速度 | 只改畫面，不改模擬 | 原有標準不變；新增 B1–B3 |
| CR-038 | [入球之後的球：籃網托住、有人接、由人傳出](CR-038-AFTER-BASKET.md)（狀態：已實作，rc.17，待 Owner 確認） | CORE-004、ANIM | 只降低反彈：球仍然會自己飛到弧頂 | 死球階段的走位；每次停頓長約 0.1 秒 | 新增 `tests/after_basket.gd`（N1–N4），原有標準不變 |
| CR-039 | [電腦球員不再急推急煞](CR-039-CALM-LEGS.md)（狀態：已實作，rc.19，待 Owner 確認） | AI、ANIM-003 | 在模擬中限制所有人的發力：會改變玩家手感 | 電腦球員的走位；平衡和難度要重新量度 | 新增 `tests/calm.gd`（S1、S2），原有標準不變 |
| CR-040 | [側滑步、斜行和後退](CR-040-SIDE-STEPS.md)（狀態：已實作，rc.20，待 Owner 確認） | ANIM-003 | 加快播放錄製片段：步頻太高而且腳會滑 | 只改畫面，不改模擬 | 新增 `tests/steps.gd` 的 B4 和 `tests/move_feet.gd`，原有標準不變 |
| CR-041 | [傳球的手臂和急停](CR-041-PASSES.md)（狀態：已實作，rc.21，待 Owner 確認） | ANIM-003 | 改模擬中的出手點：平衡和難度要重新量度 | 只改畫面，不改模擬 | 新增 `tests/passes.gd`（P1–P4），原有標準不變 |
| CR-042 | [看得到按鍵後面的人；起步和轉向站得穩](CR-042-SEE-AND-STAND.md)（狀態：已實作，rc.22，待 Owner 確認） | INPUT、ANIM-003 | 移動鏡頭或縮小按鍵：角色會變小、按鍵更難按中 | 只改畫面 | 新增 `tests/steps.gd` 的 B5、B6 和 `tests/app_defects.gd` 的透視檢查，原有標準不變 |
| CR-043 | [介面少做一半工；標記貼住頭頂；貼身不再重疊](CR-043-LIGHTER-OVERLAY.md)（狀態：已實作，rc.23，待 Owner 確認） | UI、ANIM-003、PERF | 隔格重畫介面：標記會落後於球員 | 只改畫面 | 新增 `tests/ink.gd`（I1–I4），`tests/weight.gd` 原有標準不變 |
| CR-044 | [騰空時不能憑空轉身；籃板收在下巴前；落地不跪](CR-044-IN-THE-AIR.md)（狀態：已實作，rc.24，待 Owner 確認） | PHYS、ANIM-003 | 只改畫面：畫出來的方向會和模擬不同，傳球和投籃會從錯的一邊出手 | **改模擬**，平衡和難度要重新量度 | 新增 `tests/airborne.gd`（F1–F4），原有標準不變 |
| CR-045 | [球離手之後：壓腕、扶球手鬆開、手臂收回、落地不坐低](CR-045-AFTER-THE-BALL.md)（狀態：已實作，rc.25，待 Owner 確認） | PHYS、ANIM-003 | 保留舊動作：投籃沒有壓腕，封阻的人舉手落地 | 落地煞停改慢，平衡影響細，併入下次量度 | 新增 `tests/arms.gd`（A1–A4），原有標準不變 |
| CR-046 | [球不穿過人，停波後企直](CR-046-NOT-THROUGH-PEOPLE.md)（狀態：已實作，rc.26，待 Owner 確認） | PHYS、ANIM-003 | 保留舊做法：球直穿身體，停波後全隊半蹲 | 模擬有小改動（拋球、扣籃落點、細微修正），平衡要重新量度 | 新增 `tests/ball_body.gd` |
| CR-047 | [手跟着球，手腳不會快過真人](CR-047-HANDS-AND-FEET.md)（狀態：已實作，rc.27，待 Owner 確認） | PHYS、ANIM-003 | 保留舊做法：手肘和腳掌間中閃動，抄截的手不看球 | 模擬有小改動（頭頂傳球的時間、上籃出手高度），平衡要重新量度 | 新增 `tests/hands_feet.gd` |
| CR-048 | [假投籃似投籃，起步不再跪低，腳掌不再閃位](CR-048-FAKES-AND-STARTS.md)（狀態：已實作，rc.28，待 Owner 確認） | PHYS、ANIM-003 | 保留舊做法：假投籃時球推到一臂之外，起步時膝頭差不多貼地 | 模擬有小改動（假投籃時球的位置），平衡要重新量度；W1 改了量度方法 | `tests/hands_feet.gd` 加 H6 至 H8、收緊 H4；`tests/weight.gd` W1 改由着地的腳量起 |
| CR-049 | [運球跟着去向和對手換手](CR-049-DRIBBLE-HAND.md)（狀態：已實作，rc.29，待 Owner 確認） | PHYS、ANIM-003、SKILL | 保留舊做法：轉向哪一邊都用右手運球 | 模擬有改動（運球的手），平衡要重新量度 | 新增 `tests/dribble_hand.gd` |
| CR-050 | [澳門地圖選場](CR-050-MACAU-MAP.md)（狀態：已實作，rc.30，待 Owner 確認） | UI、CAREER | 保留舊做法：只可以在選單揀球場名稱 | 存檔加一個欄位，舊存檔照樣可用；比賽模擬沒有改動 | 新增 `tests/world_flow.gd`、`world_map.gd`、`world_places.gd`、`world_text.gd` |
| CR-051 | [比賽畫面更輕，球場更有空氣感](CR-051-LIGHTER-AND-AIR.md)（狀態：已實作，rc.31，待 Owner 確認） | PERF、ART | 只降低解像度：畫面變朦，球員仍然畫兩次 | 只改畫面，不改模擬；松山天台的色調改變 | 新增 `tests/lighter.gd` |
| CR-052 | [兩隊穿隊衫，一眼分到敵我](CR-052-TEAM-KITS.md)（狀態：已實作，rc.32，待 Owner 確認） | ART、UI | 只加粗腳下的圈，或加彩色輪廓：人群重疊時仍然分不到，輪廓亦令人物變濁 | 只改畫面，不改模擬；自創角色選的球衣顏色只在練習和選單出現 | 新增 `tests/team_kits.gd` |
| CR-053 | [傳球前看到會傳給誰](CR-053-PASS-MARK.md)（狀態：已實作，rc.33，待 Owner 確認） | UI、PASS | 只在傳出後才看到對象 | 模擬行為不變，只抽出共用函數 | 新增 `tests/pass_mark.gd` |
| CR-054 | [網絡差也載入到](CR-054-POOR-NETWORK.md)（狀態：已實作，rc.34，待 Owner 確認） | WEB、PERF | 只改進度條的文字：斷線仍要由頭下載 | 只改網頁載入，不改遊戲；網站多放一份分件，舊瀏覽器用原檔 | 新增 `tests/loader.mjs` |
| CR-055 | [出了畫面的隊友](CR-055-AWAY-TAGS.md)（狀態：已實作，rc.36，待 Owner 確認） | UI | 把鏡頭拉遠：人會太小 | 只改畫面提示，不改規則；大招特寫時不再有標記浮在臉上 | 新增 `tests/away_tags.gd` |
| CR-056 | [自由走動：每個已建好的地點](CR-056-FREE-ROAM-PLACES.md)（狀態：足球測試版 alpha.13，觀音像未做） | 內容 | 一個連續的澳門大地圖：手機的三角形和下載量不夠 | 塔石的巴士站改為揀下一站 | 新增 `tests/world_ride.gd`、`tests/world_grounds.gd` |
| CR-057 | [足球聯賽、成長、紀錄和存檔](CR-057-FOOTBALL-CAREER.md)（狀態：存檔保護在 rc.37；其餘在足球測試版進行中） | 存檔、UI | 足球另用一個存檔檔案：存檔碼和備份要做兩套 | 只加一個新項目，籃球存檔內容不變 | `tests/app_defects.gd`；足球版加 `tests/fb_career.gd` |
| CR-058 | [觀音像海濱球場](CR-058-KUN-IAM-COURT.md)（狀態：已實作，rc.37，待 Owner 確認） | 美術、內容 | 只換背景、不起新場：看得出是同一個場 | 八星開放；下載增加約 0.6 MB（同版把五張圖改小後的淨數以發佈記錄為準） | `tests/spectacle.gd`、`tests/free_court.gd`、`tests/world_places.gd` |
| CR-059 | [配件](CR-059-ACCESSORIES.md)（狀態：已實作，rc.38，待 Owner 確認） | 美術、存檔、UI | 整套可換的衣服：每件都要跟六個身體重做，下載和三角形都不夠 | 只改外觀；身體的 `.skm` 改為壓縮，安裝包少 2.39 MB，下載幾乎不變 | 新增 `tests/wear.gd` |
| CR-060 | [足球的關鍵時刻：入球、擋射、搶截、中柱](CR-060-FOOTBALL-LOOKS.md)（狀態：畫面已實作，未接上比賽介面，未發行） | 足球畫面 | 只把比賽鏡頭推近：看不到最後一腳，球網和觀眾也不清楚 | 只改畫面，不改比賽模擬；入球畫面最多 3 秒，可跳過 | 新增 `tests/fb_moments.gd` |
| CR-061 | [路環市政球場](CR-061-COLOANE-COURT.md)（狀態：已實作，rc.39，待 Owner 確認） | 美術、內容、UI | 等找到球場地面的照片才做：可能永遠找不到，改為列明哪些是虛構 | 十六星開放；下載增加約 1.3 MB（以發佈記錄為準） | `tests/spectacle.gd`、`tests/free_court.gd`、`tests/world_places.gd`、`tests/l10n.gd` |
| CR-062 | [足球技巧訓練和一對一](CR-062-FOOTBALL-TRAINING.md)（狀態：進行中，足球測試版） | 足球模式、存檔、UI | 由籃球教學改：籃球的步驟和足球無關 | 只在足球加兩頁和兩項存檔；比賽規則不變 | 新增 `tests/fb_drill.gd` |
| CR-063 | [背後的山和樹不再方正](CR-063-ROUND-BACKGROUNDS.md)（狀態：已實作，rc.40、rc.42，待 Owner 確認） | 美術 | 用一張山的圖片代替模型：走近和轉鏡頭時會看出是平面 | 只改三個球場的背景；加約 19 KB | `tests/spectacle.gd`、`tests/world_places.gd` |
| CR-064 | [先入場，其他球場之後補](CR-064-COURTS-LATER.md)（狀態：已實作，rc.41，待 Owner 確認） | 載入 | 把球場畫質減低來縮小檔案：每個球場都會變差，而且加新球場時問題會再出現 | 網頁版拆成五個包；macOS 版不變 | `tests/packs.py`、`tests/loader.mjs`、`tests/wait_court.gd` |
| CR-065 | [自己定街場規則](CR-065-COURT-RULES.md)（狀態：已實作，rc.43，待 Owner 確認） | 玩法 | 每條規則在設定畫面各佔一行：設定畫面已經太滿 | 快速比賽多一個規則畫面；標準規則的比賽不變 | `tests/court_rules.gd` |
| CR-066 | [鬥射](CR-066-SHOOTOUT.md)（狀態：已實作，rc.44，待 Owner 確認） | 玩法 | 只加一個「一分鐘入幾多球」的練習：沒有對手、沒有要追的分數 | 主選單多一個入口、多一個計分方式；一般比賽不變 | `tests/shootout.gd`、`tests/shootout_rules.gd` |
| CR-067 | [足球進入主試玩入口](CR-067-FOOTBALL-IN.md)（狀態：已實作，1.1.0-alpha.16，待 Owner 確認） | 範圍 | 繼續分開兩個網址：Owner 找不到足球，亦要求盡快上線 | 主選單多一個入口；籃球比賽和存檔不變；足球仍標明測試版 | `tests/all.sh`（兩種運動） |
| CR-068 | [輕點是假動作，按住才是射球](CR-068-TAP-IS-A-FAKE.md)（狀態：已實作，1.1.0-alpha.16，待 Owner 確認） | 操作 | 只加提示、保留「向下掃」：沒有人會猜到，亦與儲力條矛盾 | 觸控輕按不再射球；近框收尾、電腦球員不變 | `tests/feel.gd` |
| CR-069 | [假動作要騙得到人](CR-069-FAKES-WORK.md)（狀態：已實作，1.1.0-alpha.17，待 Owner 確認） | AI | 縮短反應時間：會改變所有防守 | 假動作有效；電腦的假動作同樣有效，陣容平衡要重新量度 | `tests/fake_bite.gd` |
| CR-070 | [腳掌不可在一格畫面內反轉](CR-070-FEET-DO-NOT-FLIP.md)（狀態：已實作，1.1.0-alpha.17，待 Owner 確認） | 動畫 | 只限制最後的轉速：會留下錯的方向 | 慢跑片段重新烘焙；兩種運動的腳步都要重新檢查 | 自動測試、`tests/all.sh` |
| CR-071 | [足球難度要在一對一中看得出](CR-071-FOOTBALL-DUELS.md)（狀態：已實作，1.1.0-alpha.17，待 Owner 確認） | 足球電腦 | 調高高級電腦的速度：違反 FB-AI-02 | 高級電腦會主動過人；三對三勝率要重新量度 | `fb_ladder`、`tests/all.sh` |
| CR-072 | [足球四對相鄰難度都要分得開](CR-072-LEVEL-STEPS.md)（狀態：已實作，1.1.0-alpha.21，待 Owner 確認） | 足球電腦 | 令第 4 級更快：違反 FB-AI-02 | 第 3 級變易少少，第 0 級變難少少；第四部分把第 2、3 級減弱；勝率由低至高四對為 71.0%、61.0%、69.5%、63.5%（各 200 場，SIMULATED） | `tests/fb_accept.gd`、`fb_ladder`、`fb_match` |
| CR-073 | [自由模式的人站得自然，鏡頭不入柱，故事講的東西看得見](CR-073-AT-EASE.md)（狀態：第一批已實作，1.1.0-alpha.19；EASE-07 已實作，等下一個版本；EASE-05（紙船、濕衫）、EASE-06（逐步轉身）、EASE-08（地面的倒影沒有硬邊）、EASE-09（第一次轉身不停頓）和 EASE-10（各人的站姿習慣）已實作） | 自由模式 | 改寫那一句文字來避開「。）」單獨一行：下一句又會出現 | 只改自由模式和地圖；比賽的動作和模擬不變。例外：EASE-08 改了比賽也用的地面倒影算式，比賽畫面每點相差最多 1 級 | `tests/world_walk.gd`、`tests/world_text.gd`、`tests/world_grounds.gd`、`tests/world_seen.gd` |
| CR-074 | [騙到對手要有回應](CR-074-FOOLED.md)（狀態：已實作，1.1.0-alpha.19，待 Owner 確認） | 模擬、介面、特效 | 只加字幕：騙到人仍然沒有得益 | 能量和氣勢多了一個來源，陣容平衡要重新量度 | `tests/fake_bite.gd`、`tests/balance.py` |
| CR-075 | [足球假射，手機也要做得到](CR-075-FAKE-SHOT-BY-TOUCH.md)（狀態：已實作，1.1.0-alpha.19，待 Owner 確認） | 足球操作 | 加一個假射按鈕：右邊已有六個按鈕，位置不足 | 只多一個觸控手勢；其他操作不變 | `tests/fb_flow.gd`、觸控試玩 |
| CR-076 | [對手成個人沒有顏色](CR-076-OTHER-SIDE-GREY.md)（狀態：已實作，1.1.0-alpha.18，待 Owner 確認） | ART、UI | 我方穿各自的球衣、我方青綠衫、對手淺灰：各在一種場地或對色弱的人分不到 | 只改畫面，不改模擬；示範賽和練習保持彩色 | `tests/team_kits.gd` T3、T7 至 T11 |
| CR-077 | [手和球不可在一格內跳動](CR-077-HANDS-DO-NOT-JUMP.md)（狀態：已實作，1.1.0-alpha.19，待 Owner 確認） | 動畫 | 接波時兩隻手各自瞄準球的一邊：量度後仍然不合格 | 只改畫面，不改模擬；所有雙手持球的動作都要重新檢查 | `tests/anatomy.py`、`tests/hands_feet.gd` |
| CR-078 | [遠離球的人，隔一格才重新計算](CR-078-EVERY-SECOND-PICTURE.md)（狀態：已實作，1.1.0-alpha.20；運算量仍高於籃球） | 足球動畫、效能 | 刪去動作的修正步驟：會令鞋底入地和手腳跳動重新出現 | 遠處的人顯示遲一格；重播和影子要跟着改 | `tests/fb_half.gd`、`tests/fb_perf.gd` |
| CR-079 | [籃球最低難度要明顯比第二級容易](CR-079-LOWEST-LEVEL.md)（狀態：完成，1.1.0-alpha.20） | 籃球電腦球員、難度 | 重打到合格：59.5% 只差少許，但差距一直收窄 | 初學者的對手變弱 | `tests/ai_ladder.py` |
| CR-080 | [一個 Godot 檢查全部程式檔案](CR-080-ONE-READER.md)（狀態：完成，1.1.0-alpha.20） | 測試工具 | 維持每個檔案各開一次：排隊時要十分鐘以上 | 檢查結果不可變少：每次混入三個錯誤核對 | `tools/gdcheck.sh` |
| CR-081 | [龍門前無人看管的隊友要接到球](CR-081-FREE-MATE-AT-THE-GOAL.md)（狀態：建議，未實作；量度中） | 足球電腦 | 量度之後才列出 | 量度之後才列出 | `tests/fb_free.gd` |
| CR-082 | [籃球中遠離球的人，隔一格才重新計算](CR-082-BASKETBALL-EVERY-SECOND-PICTURE.md)（狀態：已實作，1.1.0-alpha.20；運算量減幅未穩定達到 15%） | 籃球動畫、效能 | 維持每格計算全部六人：每格多用約五分之一的運算 | 動作不可變差：同一場比賽兩種畫法對照 | `tests/bb_half.gd` |
| CR-083 | [足球約戰：踢館和殘局](CR-083-FOOTBALL-CALLED-OUT.md)（狀態：1.1.0-alpha.21 有五隊踢館和四個殘局；追兩球和黃金入球難度不合格，未放入） | 足球生涯、模擬的起始選項、介面、存檔 | 只加更多聯賽地區：指令要的是球隊挑戰和特殊挑戰 | 人數不等時電腦的站位；殘局不可混入足球紀錄 | `tests/fb_called.gd` |
| CR-084 | [籃球最後幾秒：電腦識得睇時間，加絕殺時刻](CR-084-LAST-SECONDS.md)（狀態：實作中，1.1.0-alpha.22） | 籃球電腦、模擬的起始選項、介面、存檔 | 只加模式、不改電腦：電腦不知道剩多少時間，最後一攻未必出手 | 打到完時間的比賽結果會變，要重新量度難度和分隊 | `tests/last_seconds.gd` |
| CR-086 | [足球好不好看、有沒有手感](CR-086-FOOTBALL-FEEL.md)（狀態：實作中；第 1、10、11 項在 1.1.0-alpha.28） | 足球鏡頭、球、慶祝、射門的反應 | 只加特效：龍門仍然在按鈕下面，看不到射門的結果 | 鏡頭退後少少，角色會細一點；標準不變 | `tests/fb_seen.gd`、`tests/fb_look.gd` |
| CR-087 | [第一眼、手感、想再玩](CR-087-FIRST-SIGHT.md)（狀態：實作中，1.1.0-alpha.22） | 主選單、載入、鏡頭、按鍵、入球一刻、完場 | 繼續量度平衡：Owner 認為暫時意義不大 | 鏡頭拉近後看不到遠處隊友；首次下載上限 | 截圖比較、`tests/l10n.gd`、`tests/packs.py` |
| CR-088 | [足球有自己的衣着和裝備](CR-088-FOOTBALL-CLOTHES.md)（狀態：已實作，1.1.0-alpha.22） | 角色模型、隊衫、配件資料、足球畫面、分包 | 只換貼圖顏色：籃球背心、護肘、高筒籃球鞋仍在，一看就不是足球 | 模型和貼圖多約 1 MB：分開一包，去足球才下載 | `tests/team_kits.gd`（T12、T13）、`tests/assets.py`、`tests/packs.py` |
| CR-090 | [每個地點都有生氣，有值得去的理由](CR-090-LIVING-PLACES.md)（狀態：實作中，1.1.0-alpha.22；到達時望到地點（LIVE-01）、走動的人和路過的車（LIVE-02）、黑沙環的廣場（LIVE-03）、圓的小樹（LIVE-04）、氹仔可以玩的滑梯（LIVE-05）、西灣湖的牛雜檔和氹仔的風箏（LIVE-06）、遠處的人有頭（LIVE-07）、氹仔公園旁的成都街（LIVE-08，1.1.0-alpha.28）已實作） | 自由模式的地點、鏡頭 | 只修正個別模型：玩家最先留意到的是空馬路和沒有人走動 | 每格 80 次繪圖的上限；塔石已有 78 次 | `tests/world_grounds.gd`、`tests/world_weight.gd` |
| CR-091 | [開場亮相](CR-091-THE-OPENING.md)（狀態：已上線，1.1.0-alpha.23） | 比賽開始前兩秒，兩種運動 | 鏡頭在真球場繞一圈：開場時六個人分散站，認不到誰是誰 | 多六個人物，只在比賽未開始時畫 | `tests/versus.gd` |
| CR-092 | [選單每一頁都看到人和球場](CR-092-FACES-AND-PLACES.md)（狀態：已上線，1.1.0-alpha.23） | 主頁以外的選單，兩種運動 | 把頭像存成圖片：素材上限只餘很少，亦不會跟着配件改變 | 第一次進入頁面時每人要建一次模型 | `tests/faces.gd` |
| CR-093 | [街頭之路要似一條路](CR-093-A-ROAD-ONE-CAN-SEE.md)（狀態：已上線，1.1.0-alpha.24） | 籃球主線的選單 | 做成可以走動的立體街道：澳門地圖和自由探索已經有 | 平板上每格較窄，文字要量度 | `tests/faces.gd`、`tests/l10n.gd` |
| CR-094 | [挑戰和紀錄要似自己的成就](CR-094-MEDALS-AND-RECORDS.md)（狀態：已上線，1.1.0-alpha.24） | 兩種運動的挑戰頁和紀錄頁 | 顯示每項挑戰的最佳成績：要改存檔格式 | 平板上每格較窄，數字會縮小 | `tests/faces.gd`、`tests/l10n.gd`、`tests/fb_words.gd` |
| CR-095 | [暫停時看到比賽打成怎樣](CR-095-THE-MATCH-SO-FAR.md)（狀態：已上線，1.1.0-alpha.24） | 兩種運動的暫停頁 | 放完整數據表：完場頁已經有 | 平板上左邊較窄 | `tests/faces.gd`、`tests/versus.gd`、`tests/l10n.gd` |
| CR-096 | [選球場時看到球場](CR-096-SEE-WHERE-YOU-PLAY.md)（狀態：已上線，1.1.0-alpha.25） | 兩種運動的快速比賽、關卡頁、足球聯賽 | 在選單裡建立真正的球場：要等載入 | 素材接近 25 MB 上限 | `tests/faces.gd`、`tests/l10n.gd`、`tests/fb_words.gd` |
| CR-097 | [足球操作逐樣教](CR-097-ONE-THING-AT-A-TIME.md)（狀態：已上線，1.1.0-alpha.25） | 足球比賽中的提示 | 強制的足球教學關卡：已有技巧訓練 | 足球存檔多一項 | `tests/fb_tips.gd` |
| CR-098 | [看得見的設定](CR-098-SETTINGS-ONE-CAN-SEE.md)（狀態：已上線，1.1.0-alpha.25） | 設定頁 | 可拖動的滑桿：手機易誤觸 | 1280 寬的畫面沒有位置放預覽 | `tests/settings.gd`、`tests/l10n.gd` |
| CR-099 | [行街和比賽用同一套按鍵](CR-099-THE-SAME-THUMBS-IN-THE-STREET.md)（狀態：已上線，1.1.0-alpha.26） | 自由探索的觸控、練習的按鍵 | 保留兩種畫法：看似兩個遊戲 | 無 | `tests/street_pad.gd` |
| CR-100 | [看得見的成長](CR-100-SEE-HOW-FAR-YOU-HAVE-COME.md)（狀態：已上線，1.1.0-alpha.26） | 兩種運動的能力頁、提示條 | 雷達圖：手機上太密 | 無 | `tests/abilities.gd` |
| CR-101 | [造型和街場規則的選擇都看得見](CR-101-EVERY-CHOICE-IN-SIGHT.md)（狀態：已上線，1.1.0-alpha.26） | 造型頁、街場規則頁 | 每項一個彈出選單：多按一次 | 無 | `tests/settings.gd`、`tests/wear.gd`、`tests/court_rules.gd` |
| CR-102 | [籃球比賽逐個按鍵教](CR-102-BASKETBALL-ONE-BUTTON-AT-A-TIME.md)（狀態：已上線，1.1.0-alpha.26） | 籃球比賽畫面、存檔（新增 `told`）、教學 | 強制先玩教學：未玩已經要上課 | 無 | `tests/bb_tips.gd`、`tests/fb_tips.gd` |
| CR-103 | [開一場比賽，一眼選好](CR-103-CHOOSE-A-MATCH-AT-A-GLANCE.md)（狀態：已上線，1.1.0-alpha.27） | 兩種運動的快速比賽、一對一、鬥射、我的球員 | 每項一個彈出選單：多按一次 | 無 | `tests/settings.gd`、`tests/l10n.gd`、`tests/fb_words.gd` |
| CR-104 | [球員頭上的字看得清](CR-104-WORDS-OVER-HEADS.md)（狀態：已上線，1.1.0-alpha.27） | 籃球比賽畫面、足球首頁 | 只加粗描邊：在觀眾前仍然看不清 | 無 | `tests/bb_tips.gd`、`tests/l10n.gd` |
| CR-105 | [殘局和對手一眼看到](CR-105-THE-MOMENT-ON-A-BOARD.md)（狀態：已上線，1.1.0-alpha.27） | 絕殺時刻、約戰兩頁 | 選中後才放大記分牌：同一資料出現三次 | 無 | `tests/last_seconds.gd`、`tests/fb_called.gd` |
| CR-106 | [訓練畫在戰術板上，守擂看得見難度](CR-106-ON-THE-TRAINERS-BOARD.md)（狀態：已上線，1.1.0-alpha.27） | 技巧訓練、守擂兩頁 | 用比賽截圖：看不出路線，也佔素材 | 無 | `tests/fb_drill.gd`、`tests/l10n.gd` |
| CR-107 | [球不藏在搖桿後面](CR-107-THE-BALL-BESIDE-THE-STICK.md)（狀態：已上線，1.1.0-alpha.27） | 籃球鏡頭 | 搖桿變淡：手指仍然遮住 | 無 | `tests/bb_seen.gd` |
| CR-108 | [用面孔揀隊友](CR-108-PICK-YOUR-TEAM-BY-FACE.md)（狀態：已上線，1.1.0-alpha.28） | 快速比賽、暫停頁 | 彈出選單：多按兩次 | 存檔可以只有一名隊友；足球紀錄新增 `mates`（舊存檔照樣可用） | `tests/settings.gd`、`tests/l10n.gd` |
| CR-109 | [足球的提示放在記分牌旁邊](CR-109-LESSON-BESIDE-THE-SCOREBOARD.md)（狀態：已上線，1.1.0-alpha.28） | 足球比賽畫面 | 放在畫面下方：會遮住搖桿和近邊球員 | 無 | `tests/fb_tips.gd` |
| CR-110 | [傳球被截走，就不再跳起接](CR-110-NO-JUMP-FOR-A-LOST-PASS.md)（狀態：已上線，1.1.0-alpha.28） | 籃球規則（空中接力） | 只改動作不改規則：人仍然會離開防守位置 | 無 | `tests/plays.gd` |
| CR-111 | [死波時，按鈕顯示下一步](CR-111-BUTTONS-SAY-WHAT-COMES-NEXT.md)（狀態：已上線，1.1.0-alpha.28） | 兩種運動的觸控按鈕 | 死波時隱藏按鈕：開球前不能先準備 | 無 | `tests/advice.gd` |
| CR-112 | [出發之前就看見可以去哪裏](CR-112-WHERE-ONE-CAN-GO.md)（狀態：已上線，1.1.0-alpha.28） | 自由模式的入口 | 直接進入地圖：不能選角色 | 無，用現有照片 | `tests/world_flow.gd` |
| CR-113 | [街上邀戰時看見對手的面孔](CR-113-WHO-ASKS-FOR-A-MATCH.md)（狀態：已上線，1.1.0-alpha.29） | 自由模式的街上 | 只放大名字：仍然要自己配對 | 無 | `tests/world_street.gd` |
| CR-114 | [打完之後的幾頁：街頭卡、教學完成、賽後拆解](CR-114-PAGES-AFTER-THE-PLAY.md)（狀態：已上線，1.1.0-alpha.29） | 籃球的守擂、教學、賽後頁面 | 只改顏色：仍然要讀字才知道是甚麼卡 | 無，圖案由程式畫 | `tests/pages.gd` |
| CR-115 | [出場之前看見兩邊的人](CR-115-BOTH-SIDES-BEFORE-A-STAGE.md)（狀態：已上線，1.1.0-alpha.29） | 街頭之路的關卡頁 | 只在比賽開始時介紹：那時已不能換人 | 無 | `tests/pages.gd`、`tests/faces.gd` |
| CR-116 | [足球：練習的結果和聯賽下一場](CR-116-FOOTBALL-RESULT-AND-ROUND.md)（狀態：已上線，1.1.0-alpha.29） | 足球練習的結果頁、聯賽頁 | 只放大數字：仍然看不到離下一粒星有多遠 | 無 | `tests/pages.gd`、`tests/fb_words.gd` |
| CR-117 | [等候球場下載的畫面](CR-117-WAITING-FOR-A-COURT.md)（狀態：已上線，1.1.0-alpha.29） | 等候頁、網頁的下載程式多報一個大小 | 只加 MB：仍然看不到要去的地方 | 無 | `tests/wait_court.gd` |
| CR-118 | [守擂、絕殺時刻和鬥射：一眼看懂](CR-118-HOLD-AND-LAST-SECONDS.md)（狀態：已上線，1.1.0-alpha.30） | 守擂頁、絕殺時刻頁 | 只縮短文字：仍然要自己計分 | 無，圖由程式畫 | `tests/pages.gd`、`tests/last_seconds.gd` |
| CR-119 | [籃球：自己的角色不會被按鈕遮住](CR-119-OWN-MAN-CLEAR-OF-THE-BUTTONS.md)（狀態：已上線，1.1.0-alpha.30） | 比賽鏡頭 | 逐個按鈕變透明：仍然看不清自己 | 無 | `tests/bb_seen.gd` |
| CR-120 | [射球的力度條和評語看得見](CR-120-SHOT-WORDS-BESIDE-HIM.md)（狀態：已上線，1.1.0-alpha.30） | 比賽畫面 | 固定放在畫面中央：離開角色，眼睛要跳來跳去 | 無 | `tests/shot_words.gd` |
| CR-121 | [「落雨時間」開了要看得見](CR-121-ONE-SEES-THE-RAIN.md)（狀態：已上線，1.1.0-alpha.30） | 比賽畫面 | 開了大招之後角色和球跟平時一樣；特效池在最忙的一刻裝不下（KI-97） | 無 | `tests/spectacle.gd` |
| CR-122 | [地圖上的地名不會被遮住](CR-122-NAMES-ON-THE-MAP.md)（狀態：已上線，1.1.0-alpha.30） | 自由模式的地圖 | 只縮小名字：仍然會被資料卡蓋住 | 無 | `tests/world_map.gd` |
| CR-123 | [足球：球在遠邊線時，看得清自己的人](CR-123-CAMERA-AT-THE-FAR-LINE.md)（狀態：已上線，1.1.0-alpha.31） | 足球鏡頭 | 只行近：站在後面的人會沒有了腳，球在按鈕後面 | 遠邊線時少看到一些離球遠的人 | `tests/fb_cam.gd` |
| CR-125 | [開了大招，就說現在做甚麼](CR-125-WHAT-THE-MOVE-IS-GOOD-FOR.md)（狀態：已上線，1.1.0-alpha.30） | 比賽畫面、按鈕發亮 | 只在角色頁說明：比賽中沒有人記得 | 無 | `tests/ult_now.gd` |
| CR-126 | [同一件事只彈一塊牌](CR-126-ONE-PLATE-THAT-COUNTS.md)（狀態：已上線，1.1.0-alpha.30） | 比賽畫面 | 縮短顯示時間：仍然會同時有兩塊 | 無 | `tests/bb_tips.gd` |
| CR-128 | [聽得出是哪一招](CR-128-HEAR-WHICH-MOVE.md)（狀態：已上線，1.1.0-alpha.30） | 聲音，兩種運動 | 每招錄一個新聲音：增加下載量 | 無 | `tests/ult_sound.gd` |
| CR-139 | [打破自己的紀錄，當場知道](CR-139-PERSONAL-BESTS.md)（狀態：已上線，1.1.0-alpha.34） | 賽後頁、角色頁、存檔（加一項，不改版本號） | 放進賽後的文字行：最多四行，會擠走解鎖球場的消息；只記一個總紀錄：六個角色各有所長，換角色就沒有目標 | 無 | `tests/tops.gd` |
| CR-140 | [特效大升級：在手機上看得見、感覺得到](CR-140-EFFECTS-ONE-CAN-FEEL.md)（狀態：已上線，1.1.0-alpha.34） | 兩種運動的特效、場地 shader、畫面邊框 | 只放大現有圖形：日光下白光疊在亮的地方仍然看不見 | 場地在大場面時變暗最多約 1.5 秒 | `tests/fx_big.gd`、`tests/spectacle.gd` |
| CR-137 | [在街上影一張相](CR-137-STREET-PHOTO.md)（狀態：已上線，1.1.0-alpha.38） | 自由模式：街上的小按鈕、取景畫面、鏡頭 | 沿用街上的鏡頭：永遠在主角背後；有人走過就靠近主角：鏡頭會衝前 | 無新素材 | `tests/world_photo.gd` |
| CR-138 | [入球特寫：由第一格起就看得出是哪一隊](CR-138-WHOSE-BASKET-FROM-THE-FIRST-PICTURE.md)（狀態：已上線，1.1.0-alpha.34） | 籃球特寫卡、上籃和封阻的特效 | 保留按入球方式分色的底色，只加一條隊色邊：第一眼仍然看錯 | 無 | `tests/who_did_it.gd` |
| CR-141 | [技能：每人有自己的招，掣着燈就用得](CR-141-SKILLS.md)（狀態：已上線，1.1.0-alpha.35） | 籃球比賽、按鈕、角色頁、存檔 | 每個技能加一粒掣：手機右邊已經有六粒，而且兩隻參考遊戲的玩家都嫌掣多；抽卡或限額成長：違反 `docs/27` 和 `docs/01A` §4 | 無 | `tests/skills.gd` |
| CR-142 | [足球技能：同一套結構，用在街頭足球](CR-142-FOOTBALL-SKILLS.md)（狀態：已上線，1.1.0-alpha.36） | 足球比賽、按鈕、技能頁、存檔 | 直接沿用籃球的技能：處境不同，沒有意思；加新的掣：同 CR-141 | 無 | `tests/fb_skills.gd` |
| CR-147 | [接波的一刻看得見球和臉](CR-147-SEE-THE-CATCH.md)（狀態：已上線，1.1.0-alpha.40） | 籃球接波的特效 | 取消特效：接波會變得平淡 | 無 | `tests/spectacle.gd` |
| CR-149 | [字牌不遮住球](CR-149-A-PLATE-NEVER-HIDES-THE-BALL.md)（狀態：已上線，1.1.0-alpha.42） | 籃球比賽畫面，頭上的字牌 | 牌變透明：字和球都看不清 | 牌有時在身旁，會遮住旁邊的人 | `tests/plates.gd` |
| CR-150 | [掣發金光，隔 0.4 秒才按，技能也要出到](CR-150-GOLD-MEANS-GO.md)（狀態：已上線，1.1.0-alpha.42） | 籃球技能的按鈕和動作 | 只延長金光：量度過，幾乎沒有分別 | 電腦的偷球技能落空時也要休息 | `tests/gold.gd` |
| CR-148 | [手指放在角色上](CR-148-A-FINGER-ON-THE-HERO.md)（狀態：已上線，1.1.0-alpha.41） | 首頁、角色頁、衣櫃 | 加說明文字：頁面已經夠多字 | 首頁中間多了一塊可以按的範圍，在所有按鈕下面 | `tests/hero_pad.gd` |
| CR-146 | [叫波，隊友有反應](CR-146-A-CALL-IS-HEARD.md)（狀態：已上線，1.1.0-alpha.40） | 籃球隊友的決定、頭部動作、一句提示 | 「要球」必定有球：路線被封也硬傳，會被截走，也違反設計文件 | 無 | `tests/calls.gd` |
| CR-144 | [波未到手，已經可以按射波](CR-144-READY-BEFORE-THE-CATCH.md)（狀態：已上線，1.1.0-alpha.39） | 籃球的按鈕、按鍵記憶、技能燈號 | 連「傳波」也提早換上：連按「要球」的人會把球即時傳走 | 無 | `tests/early.gd` |
| CR-145 | [籃球是真實大小](CR-145-TRUE-BALL.md)（狀態：已上線，1.1.0-alpha.38） | 籃球的畫法 | 只縮小放大倍數：球仍然會隨距離變大 | 無 | `tests/ball_body.gd` |
| CR-143 | [金色按鈕：看得見，也來得及按](CR-143-GOLD-ONE-CAN-CATCH.md)（狀態：已上線，1.1.0-alpha.38） | 籃球技能的判斷、按下到出手之間 | 只加長寬限，不讓名字跟住那一下走：等波回手時處境變了，仍然是普通動作 | 無 | `tests/skills.gd` |
| CR-135 | [每種運動有自己的歌](CR-135-SONGS.md)（狀態：已上線，1.1.0-alpha.32） | 聲音、網頁包裹 | 把鼓、和弦、主音分開檔案再即時混合：網頁版不能保證同步；放在第一個包裹：第一次載入會多 0.4 MB | 素材 +0.7 MB | `tests/music.gd`、`tests/packs.py` |
| CR-136 | [贏了之後，跟隊友影一張相](CR-136-PHOTO.md)（狀態：已上線，1.1.0-alpha.32） | 賽後頁、新的影相頁、網頁外殼、快門聲 | 直接下載檔案：iPhone 不能直接存進相簿；重新起一個球場：足球賽後的重播要靠原來的球場 | 素材 +16 KB | `tests/photo.gd` |
| CR-134 | [賽後頁的全場最佳](CR-134-THE-BEST-OF-THE-MATCH.md)（狀態：已上線，1.1.0-alpha.32） | 賽後頁，兩種運動 | 改為做自己的慶祝動作：窗太細，亦與背後場景重複 | 無 | `tests/best_one.gd` |
| CR-133 | [足球贏波一刻，影正面](CR-133-THE-WINNERS-IN-FOOTBALL.md)（狀態：已上線，1.1.0-alpha.31） | 足球完場鏡頭 | 再播一次最後入球：打和、時間完就沒有；賽後已經有重播 | 無 | `tests/fb_party.gd` |
| CR-132 | [贏波一刻，影正面](CR-132-THE-WINNERS.md)（狀態：已上線，1.1.0-alpha.31） | 籃球完場鏡頭 | 只把鏡頭轉到正面：三人原地舉手，仍然是企定的；為籃球另做六套動作：足球已有，而且六種身形都試過 | 無 | `tests/party.gd` |
| CR-131 | [慶祝動作，自己揀](CR-131-A-CHEER-OF-ONES-OWN.md)（狀態：已上線，1.1.0-alpha.31） | 足球入球慶祝、兩種運動的角色頁及賽後頁、存檔 | 一開始全部可選：贏了誰就學到誰的，才有收集的樂趣；用成長點換：會變成要儲點才可以玩 | 無 | `tests/fb_own_cheer.gd` |
| CR-130 | [入球一刻，一眼看出是誰](CR-130-WHO-DID-IT.md)（狀態：已上線，1.1.0-alpha.31） | 比賽畫面，兩種運動 | 只把名字放大：仍要讀完才知道是哪一邊 | 無 | `tests/who_did_it.gd` |
| CR-129 | [打完再看一次最好的幾球](CR-129-THE-BEST-PLAYS-AGAIN.md)（狀態：已上線，1.1.0-alpha.31） | 賽後頁、重播，兩種運動 | 足球重新計算整場再播：要另外保存每一格的操作，畫面亦未必與當時相同 | 無 | `tests/fb_reel.gd`、`tests/clip_plate.gd` |
| CR-123 | [足球：球在遠邊線時，看得清自己的人](CR-123-CAMERA-AT-THE-FAR-LINE.md)（狀態：已上線，1.1.0-alpha.31） | 足球鏡頭 | 只行近：站在後面的人會沒有了腳，球在按鈕後面 | 遠邊線時少看到一些離球遠的人 | `tests/fb_cam.gd` |
| CR-124 | [路環：落車之後可以行入村](CR-124-COLOANE-ON-FOOT.md)（狀態：已上線，1.1.0-alpha.34） | 自由模式多一個地點 | 只留比賽：地圖上的村永遠只是背景 | 新素材不多於 300 KB | `world_grounds.gd coloane` |
| CR-127 | [足球：開了大招，就說現在做甚麼；對手開了，就說怎樣防](CR-127-FOOTBALL-WHAT-THE-MOVE-IS-GOOD-FOR.md)（狀態：已上線，1.1.0-alpha.32） | 足球比賽畫面、按鈕的亮燈 | 寫在角色頁：比賽中看不到 | 無；規則不變 | `tests/fb_now.gd` |
| CR-151 | [主畫面的 logo](CR-151-A-LOGO-FOR-THE-HOME-SCREEN.md)（狀態：已上線，1.1.0-alpha.43） | 圖示、入口頁、遊戲頁、打包 | 角色半身像：縮到主畫面大小，面太細 | 舊的主畫面圖示要刪除再加 | `tests/home_icon.py` |
| CR-152 | [波在近角時，畫面不是一半空地](CR-152-THE-PICTURE-IS-NOT-HALF-EMPTY.md)（狀態：已上線，1.1.0-alpha.45） | 足球鏡頭 | 在空地加裝飾：球員仍然太擠；禁止空地：有時沒有其他位置 | 無 | `tests/fb_cam.gd`（C8） |
| CR-153 | [足球叫波，一定有回應](CR-153-FOOTBALL-HEARS-A-CALL.md)（狀態：已上線，1.1.0-alpha.46） | 足球隊友、頭上的字、動作 | 禁止冒險傳波：量度後多數傳得到 | 無 | `tests/fb_call.gd`（K4 至 K6） |
| CR-154 | [皇冠跟着人走](CR-154-THE-CROWN-GOES-WITH-HIM.md)（狀態：已上線，1.1.0-alpha.47） | 兩種運動的特效 | 噴漆、光柱、頭像小窗；玩法 | 無 | `tests/fx_big.gd`（E9） |
| CR-155 | [提示要是真的](CR-155-A-HINT-THAT-IS-TRUE.md)（狀態：已上線，1.1.0-alpha.47） | 兩種運動的教學提示 | 字句、次數、先後 | 無 | `tests/bb_tips.gd`、`tests/fb_tips.gd` |
| CR-156 | [投籃評語一直看得見](CR-156-THE-WORD-STAYS-IN-SIGHT.md)（狀態：已上線，1.1.0-alpha.48） | 籃球比賽畫面 | 字句、大小、時間；力度條 | 無 | `tests/shot_words.gd`（W5） |
| CR-157 | [教學的字不擋籃板](CR-157-THE-COACH-DOES-NOT-HIDE-THE-BASKET.md)（狀態：已上線，1.1.0-alpha.48） | 籃球教學、自由練習 | 字句、步驟；比賽中的提示 | 無 | `tests/shot_words.gd`（W6）、`tests/app_defects.gd` |
| CR-158 | [地上的噴漆淡走時不變成污漬](CR-158-PAINT-GOES-CLEAN.md)（狀態：已上線，1.1.0-alpha.49） | 兩種運動的特效 shader | 所有特效一齊改：光柱和光暈會突然亮很多 | 無 | `tests/paint_look.gd`（要開視窗） |
| CR-159 | [對手的好球不用金色](CR-159-GOLD-IS-OURS.md)（狀態：已上線，1.1.0-alpha.49） | 籃球比賽畫面的大字和小字 | 字句、大小、時間；哨子、加時等不屬於任何一隊的字仍是金色 | 無 | `tests/who_did_it.gd`（C3） |
| CR-160 | [重播一定是同一場波](CR-160-THE-SAME-MATCH.md)（狀態：已上線，1.1.0-alpha.50） | 籃球「最後一球」和精華重播、輸入記錄 | 比賽、電腦的決定、鏡頭走法；足球 | 無 | `tests/arc.gd`（B4、B5）、`tests/ult_now.gd`（U6） |
| CR-161 | [對戰卡不切走任何人的頭頂](CR-161-NO-HEAD-CUT-OFF.md)（狀態：已上線，1.1.0-alpha.51） | 比賽前的對戰卡，兩種運動 | 身形、站位、文字 | 無 | `tests/versus.gd` |
| CR-162 | [入球特寫要看得見那一下](CR-162-SEE-HIM-DO-IT.md)（狀態：已上線，1.1.0-alpha.51） | 足球入球之後的短重播 | 普通射門的重播、慶祝、比賽規則 | 無 | `tests/fb_moments.gd`（G11） |
| CR-163 | [進攻時限不再像分數](CR-163-WHOSE-TIME-IT-IS.md)（狀態：已上線，1.1.0-alpha.52） | 籃球比賽中的分數牌 | 時限秒數、規則、籃板計時牌 | 無 | `tests/dial.gd` |
| CR-164 | [入球之後分數牌不再消失](CR-164-THE-POINTS-STAY.md)（狀態：已上線，1.1.0-alpha.52） | 籃球入球小圖出現時的分數牌 | 小圖、提示的內容 | 無 | `tests/dial.gd`（D5） |
| CR-165 | [對戰卡上每個人的臉都看得見](CR-165-EVERY-FACE.md)（狀態：已上線，1.1.0-alpha.52） | 對戰卡的站位，兩種運動 | 身形、文字、鏡頭 | 無 | `tests/versus.gd` |
| CR-166 | [地區聯賽頁一眼看到由第一區打到第四區](CR-166-FOUR-DISTRICTS.md)（狀態：已上線，1.1.0-alpha.53） | 足球地區聯賽的開季頁 | 賽制、開放條件、獎勵 | 無 | `tests/pages.gd` |
| CR-167 | [場地相片清楚一倍](CR-167-SHARP-PLACES.md)（狀態：已上線，1.1.0-alpha.53） | 所有用到場地相片的頁面 | 場地、排位、第一次下載的上限 | 無 | `tests/faces.gd`、`tests/packs.py`、`tests/assets.py` |
| CR-168 | [一對一是兩個人面對面](CR-168-FACE-TO-FACE.md)（狀態：已上線，1.1.0-alpha.54） | 足球「一對一」的揀人頁 | 規則、難度、能力數字、電腦打法 | 無 | `tests/pages.gd` |
| CR-169 | [約戰頁見到對手三個人企在自己的場](CR-169-THE-POSTER.md)（狀態：已上線，1.1.0-alpha.54） | 足球「約戰」頁 | 陣容、規則、難度、星星、開放條件 | 無 | `tests/pages.gd`、`tests/fb_called.gd` |
| CR-170 | [貼身時，字不遮住另一個人](CR-170-WORDS-OFF-THE-OTHER-MAN.md)（狀態：已上線，1.1.0-alpha.54） | 足球比賽中人旁邊彈出的字 | 字的內容、出現的時間 | 無 | `tests/fb_words.gd` CR-086 |
| CR-171 | [五個籃球直接揀](CR-171-FIVE-BALLS.md)（狀態：已上線，1.1.0-alpha.55） | 籃球「角色」頁的籃球外觀 | 解鎖條件、波的大小和物理 | 無 | `tests/pages.gd` |
| CR-172 | [挑戰頁寫明自己差幾多](CR-172-HOW-NEAR.md)（狀態：已上線，1.1.0-alpha.55） | 籃球和足球的「挑戰」頁、存檔多一欄 | 挑戰的條件和獎勵 | 舊存檔照用 | `tests/pages.gd`、`tests/app_defects.gd`、`tests/fb_career.gd` |
| CR-173 | [足球快速比賽：一行人，大球場相](CR-173-ONE-ROW.md)（狀態：已上線，1.1.0-alpha.55） | 足球「快速比賽」頁的版面 | 選項和規則 | 無 | `tests/pages.gd`、`tests/settings.gd` |
| CR-174 | [比分牌的字在手機上看得清](CR-174-READ-THE-BOARD.md)（狀態：已上線，1.1.0-alpha.56） | 兩種運動的比分牌 | 比分牌的大小和位置、規則 | 無 | `tests/dial.gd` D6 |
| CR-175 | [七頁用盡整頁闊度](CR-175-WHOLE-WIDTH.md)（狀態：已上線，1.1.0-alpha.56） | 角色、足球能力、技巧訓練、技能、造型、慶祝動作、澳門街場 | 數值、訓練內容、獎勵 | 無 | `tests/pages.gd`、`tests/abilities.gd`、`tests/fb_drill.gd` |
| CR-176 | [完場頁寫明差一點的挑戰](CR-176-NEARLY.md)（狀態：已上線，1.1.0-alpha.57） | 兩種運動的完場頁 | 挑戰的條件、獎勵和存檔 | 無 | `tests/pages.gd` |
| CR-177 | [「絕殺時刻」用盡整頁闊度](CR-177-CLUTCH-WIDTH.md)（狀態：已上線，1.1.0-alpha.57） | 籃球「絕殺時刻」頁的版面 | 局面、難度和星星 | 無 | `tests/pages.gd` |
| CR-178 | [平板的籃球「快速比賽」用盡整頁](CR-178-QUICK-TABLET.md)（狀態：已上線，1.1.0-alpha.58） | 平板上籃球「快速比賽」頁的版面 | 手機版面、選項和規則 | 無 | `tests/pages.gd` |
| CR-179 | [持球記號不再似第二個籃球](CR-179-ONE-BALL.md)（狀態：已上線，1.1.0-alpha.58） | 籃球比賽中持球的人頭頂的記號 | 記號何時出現、隊色、籃球大小 | GRY-08 | `tests/team_kits.gd` |
| CR-180 | [足球有自己的聲音，電話聽得到拍球](CR-180-SOUND-OF-FOOTBALL.md)（狀態：已上線，1.1.0-alpha.59） | 足球比賽的球、圍板、門柱、球網、剷球聲；籃球拍球聲 | 歌曲、觀眾、哨子、大招聲音、音量設定 | 無 | `tests/fb_sound.gd` |
| CR-181 | [差一點就入，觀眾會嘆](CR-181-SO-CLOSE.md)（狀態：已上線，1.1.0-alpha.59） | 籃球比賽中觀眾的聲音和動作；自由漫遊的足球聲 | 投籃判定、機率、籃框物理 | 無 | `tests/so_close.gd` |
| CR-182 | [黑沙環球場不再有一塊灰色方格](CR-182-NO-GREY-SQUARE.md)（狀態：已上線，1.1.0-alpha.60） | 黑沙環足球場地面的一塊修補位 | 其他地面、球場大小、物理 | 無 | 圖片逐點比較、`tests/assets.py` |
| CR-183 | [射波時，提示牌讓開籃框](CR-183-ADVICE-STEPS-BACK.md)（狀態：已上線，1.1.0-alpha.60） | 籃球比賽畫面左上角的提示牌 | 牌的位置、字句、時間和次數；足球 | 無 | `tests/bb_tips.gd` |
| CR-184 | [去到足球場，主角穿足球衫](CR-184-DRESSED-FOR-THE-PITCH.md)（狀態：已上線，1.1.0-alpha.60） | 自由漫遊時主角的衣服 | 有籃球場的地點、比賽中的隊衫、下載次序 | 無 | `tests/world_grounds.gd` |
| CR-185 | [到達球場的第一眼](CR-185-FIRST-STEP.md)（狀態：已上線，1.1.0-alpha.61） | 自由漫遊在黑沙環、氹仔、南岸、觀音像、路環的出場位置 | 由巴士到達、比賽後回到原位、其他地點 | 無 | `tests/world_grounds.gd` |
| CR-186 | [「我的球員」用盡整頁，特質一眼看到加減](CR-186-OWN-PLAYER-PAGE.md)（狀態：已上線，1.1.0-alpha.61） | 自創球員頁的版面和特質格 | 特質數值、上限、總能力 | 無 | `tests/pages.gd` |
| CR-187 | [足球主頁的角色踩住波等開波](CR-187-A-FOOT-ON-THE-BALL.md)（狀態：已上線，1.1.0-alpha.62） | 足球主頁的角色動作 | 比賽、規則、存檔 | 無 | `tests/fb_rest.gd` |
| CR-188 | [選單裏的角色放鬆企，籃球角色攬住波](CR-188-AT-EASE-WITH-THE-BALL.md)（狀態：已上線，1.1.0-alpha.62） | 選單、對陣卡和賽後頁的角色姿勢 | 比賽、規則、存檔 | 無 | `tests/poser.gd` |
| CR-189 | [贏了之後，角色做自己的慶祝動作](CR-189-THE-WINNERS-OWN-CHEER.md)（狀態：已上線，1.1.0-alpha.63） | 賽後頁和完結頁的角色、兩種運動的用字 | 比賽、紀錄、獎勵、存檔 | 無 | `tests/win_view.gd` |
| CR-190 | [街坊會撐你](CR-190-THE-STREET-TAKES-SIDES.md)（狀態：已上線，1.1.0-alpha.63） | 觀眾動作和歡呼聲 | 比賽、規則、難度、存檔、素材 | 無 | `tests/crowd_side.gd` |
| CR-191 | [入波的人在日光下慶祝](CR-191-HE-CHEERS-BY-DAYLIGHT.md)（狀態：已上線，1.1.0-alpha.64） | 足球入波後的重播和慶祝鏡頭 | 比賽、鏡頭位置、重播長度 | 無 | `tests/fb_moments.gd` G12 |
| CR-192 | [全場最佳的人會說話](CR-192-THE-BEST-MAN-SPEAKS.md)（狀態：已上線，1.1.0-alpha.64） | 兩種運動的賽後頁 | 比賽、獎勵、存檔、素材 | 無 | `tests/quip.gd` |
| CR-193 | [開場前，對手先開口](CR-193-THE-RIVAL-SPEAKS-FIRST.md)（狀態：已上線，1.1.0-alpha.65） | 開場對陣卡 | 比賽、對陣卡的長度、存檔、素材 | 無 | `tests/versus.gd` |
| CR-194 | [街頭之路每一關，對手說的都不同](CR-194-WORDS-FOR-EVERY-STAGE.md)（狀態：已上線，1.1.0-alpha.65） | 街頭之路、足球聯賽決賽的開場卡 | 比賽、對陣卡的長度、獎勵、存檔、素材 | 無 | `tests/versus.gd` |
| CR-195 | [這條街有結局](CR-195-THE-ENDING.md)（狀態：已上線，1.1.0-alpha.66） | 賽後頁、結局頁、街頭之路頁、足球聯賽頁 | 比賽、獎勵、存檔格式、素材 | 無 | `tests/finale.gd` |
| CR-196 | [足球的頁，腳下有球](CR-196-A-BALL-ON-EVERY-FOOTBALL-PAGE.md)（狀態：已上線，1.1.0-alpha.67） | 足球分頁、對陣卡、結局頁的球員；訓練頁文字 | 比賽、首頁、素材 | 無 | `tests/poser.gd` |
| CR-197 | [對手的光是紅色，不是金色](CR-197-WHOSE-LIGHT.md)（狀態：已上線，1.1.0-alpha.68） | 兩種運動比賽中的特效光、大招、殘影、輪廓光 | 特效的大小、時間、次數；操作；勝率 | 無 | `tests/whose_light.gd` |
| CR-198 | [對手記得你](CR-198-THEY-REMEMBER.md)（狀態：已上線，1.1.0-alpha.69） | 開場對陣卡、存檔新增 `met` | 比賽、難度、獎勵、素材、字型 | 無 | `tests/met.gd`、`tests/versus.gd` |
| CR-199 | [足球畫面下方少些空地](CR-199-LESS-EMPTY-GROUND.md)（狀態：試過，不採用） | 足球鏡頭 | 沒有改動 | 無 | `tests/fb_seen.gd` |
| CR-200 | [街坊都聽說了你上一場](CR-200-THE-NEIGHBOURS-HAVE-HEARD.md)（狀態：已上線，1.1.0-alpha.69） | 自由模式的街坊對話、存檔新增 `gossip` | 比賽、名聲、故事、素材、字型 | 無 | `tests/gossip.gd` |
| CR-201 | [入波後隊友擊掌](CR-201-HANDS-TOGETHER.md)（狀態：進行中） | 籃球死球時兩名隊友的走位、手臂動作、聲音 | 命中、比分、時間、足球、素材 | 無 | `tests/fives.gd` |
| CR-202 | [足球頭槌：波不再穿過個頭](CR-202-A-HEADER-IS-NOT-A-GHOST.md)（狀態：已上線，1.1.0-alpha.70） | 足球頭槌時頭和身體的位置 | 力量、準繩、籃球、素材 | 無 | `tests/fb_heads.gd` |
| CR-203 | [干擾入球之後，籃網都要攔住個波](CR-203-THE-NET-HOLDS-IT-TOO.md)（狀態：已上線，1.1.0-alpha.70） | 入波之後的籃網、執波的人 | 判決、命中率、足球、素材 | 無 | `tests/after_basket.gd` |
| CR-204 | [傳中有人頂，有人凌空抽](CR-204-MET-IN-THE-AIR.md)（狀態：已上線，1.1.0-alpha.71） | 足球電腦球員的傳中、頭槌、凌空，等傳中時的站姿 | 按鍵、能力值、籃球、素材 | 無 | `tests/fb_cross.gd` |
| CR-205 | [足球開波後，電腦不會馬上遠射](CR-205-NO-SHOT-STRAIGHT-FROM-THE-WHISTLE.md)（狀態：已上線，1.1.0-alpha.71） | 足球開波頭四秒的電腦射門 | 玩家射門、技能、難度、籃球 | 無 | `tests/fb_opening.gd` |
| CR-206 | [足球守擂，贏了留場](CR-206-WINNERS-STAY-ON.md)（狀態：已上線，1.1.0-alpha.72） | 足球新模式：先入兩球，贏了留場選街頭卡，下一隊換踢法；最高連勝另記 | 籃球守擂、按鍵、素材 | 存檔新增 `fb.hold` | `tests/fb_hold.gd` |
| CR-207 | [守擂對手的打法跟開場前說的一樣](CR-207-THEY-PLAY-AS-ANNOUNCED.md)（狀態：已上線，1.1.0-alpha.72） | 籃球守擂每隊有自己的打法，跟對戰卡的提示一致 | 文字、素材、其他模式 | 無 | `tests/hold_styles.gd` |
| CR-208 | [防守時看得見對手](CR-208-SEE-WHOM-YOU-GUARD.md)（狀態：已上線，1.1.0-alpha.72） | 籃球鏡頭防守時照顧對手，空位的人不再在畫面外 | 進攻時的鏡頭、足球 | 無 | `tests/bb_seen.gd` V6 |
| CR-209 | [守的時候看得見自己的龍門](CR-209-SEE-YOUR-OWN-GOAL.md)（狀態：已上線，1.1.0-alpha.73） | 足球鏡頭在對手攻近時影到整個己方龍門 | 進攻時的鏡頭、籃球 | 無 | `tests/fb_seen.gd` S4 |
| CR-210 | [平板的頁面用足整個高度](CR-210-TABLET-PAGES.md)（狀態：已上線，1.1.0-alpha.73） | 平板 11 個選單頁向下撐開 | 手機、比賽畫面 | 無 | `tests/tall.gd` |
| CR-211 | [你對這個對手幾勝幾負](CR-211-HEAD-TO-HEAD.md)（狀態：已上線，1.1.0-alpha.73） | 一對一頁和賽後頁顯示對主要對手的戰績 | 勝負的計算、難度、獎勵 | 無 | `tests/met.gd` M6 |
| CR-212 | [大廈的球衣畫上一排大廈](CR-212-BAO-SKYLINE.md)（狀態：已上線，1.1.0-alpha.73） | 55 號籃球球衣的圖案 | 其他五人、足球球衣 | 無 | `tests/assets.py` |
| CR-213 | [衫邊的滾邊不再斷開](CR-213-CLEAN-HEMS.md)（狀態：已上線，1.1.0-alpha.73） | 六人兩套球衣的滾邊升高約 3 毫米 | 貼圖、滾邊闊度、動作 | 無 | `tests/gear.py`、`tests/assets.py` |
| CR-214 | [平板的賽後頁用足高度](CR-214-TABLET-RESULTS.md)（狀態：已上線，1.1.0-alpha.73） | 平板賽後頁的數據表和得獎行放大 | 手機、數據內容 | 無 | `tests/tall.gd` T5 |
| CR-215 | [教學指着要按的按鈕](CR-215-THE-LESSON-POINTS.md)（狀態：已上線，1.1.0-alpha.74） | 籃球教學的觸控標示；入樽那步先退出去助跑 | 比賽、練習、入樽條件、鍵盤和手掣 | 無 | `tests/lesson.gd` |
| CR-216 | [足球訓練教怎樣做，射門不推桿也向着龍門](CR-216-FOOTBALL-TRAINING-TEACHES.md)（狀態：已上線，1.1.0-alpha.74） | 四個技巧訓練的示範；不推桿的射門方向；示範圈的節奏 | 星的標準、比賽規則、比賽中的電腦 | 無 | `tests/fb_lesson.gd` |
| CR-217 | [頭幾場比賽，按鈕自己示範怎樣按](CR-217-SHOWN-IN-THE-MATCH.md)（狀態：已上線，1.1.0-alpha.74） | 比賽提示出現時的觸控示範圈 | 提示的文字和次數、比賽、鍵盤和手掣 | 無 | `tests/lesson.gd`、`tests/fb_lesson.gd` |
| CR-218 | [自由探索第一次入場，推桿示範怎樣走](CR-218-SHOWN-HOW-TO-WALK.md)（狀態：已上線，1.1.0-alpha.74） | 自由探索的觸控提示 | 走路、鏡頭、鍵盤和手掣的提示 | 無 | `tests/world_street.gd` |
| CR-219 | [控球練習沒有射門](CR-219-KEEP-BALL-HAS-NO-SHOT.md)（狀態：已上線，1.1.0-alpha.75） | 足球「控球」練習的按鈕 | 其他練習、比賽 | 無 | `tests/fb_lesson.gd` |
| CR-220 | [等你郁第一下才開始計時](CR-220-THE-CLOCK-WAITS.md)（狀態：已上線，1.1.0-alpha.76） | 足球未取得星的練習 | 有星的練習、比賽 | 無 | `tests/fb_lesson.gd` |
| CR-221 | [花式和技能不走步](CR-221-NO-TRAVELLING.md)（狀態：已上線，1.1.0-alpha.76） | 籃球持球起步的腳步 | 運球中的花式、收球後的步數 | 無 | `tests/hands_feet.gd`、`tests/move_feet.gd` |
| CR-222 | [防守扇形：企啱位就有用](CR-222-THE-FAN-OF-DEFENCE.md)（狀態：已上線，1.1.0-alpha.76） | 籃球貼防、干擾、封阻、抄截、撞停 | 命中的基本算法、大招 | 無 | `tests/guard.gd`、`tests/unit.gd` |
| CR-223 | [犯規之後有罰球和點球](CR-223-FREE-KICKS-AND-PENALTIES.md)（狀態：已上線，1.1.0-alpha.76） | 足球比賽的犯規、罰球、點球、龍門球，特效和規則頁 | 足球練習、籃球、舊存檔 | 比賽中取消離場 3 秒 | `tests/fb_restarts.gd` |
| CR-224 | [進攻犯規，以及犯規、違例的特效](CR-224-FOULS-YOU-CAN-SEE.md)（狀態：已上線，1.1.0-alpha.76） | 籃球犯規、違例的規則和畫面 | 投籃犯規、罰球 | 無 | `tests/guard.gd`、`tests/rules.gd` |
| CR-225 | [六名新角色的樣貌、球衣和動作](CR-225-SIX-NEW-LOOKS.md)（狀態：已上線，1.1.0-alpha.76） | 六個新身體、兩套球衣、慶祝、站姿、兩個後載的包；全部素材上限 25 → 28.5 MB | 原有六人的檔案、主選單前 19.5 MB 的上限 | 無 | `tests/packs.py`、`tests/assets.py`、`tests/wait_court.gd`、`tests/wear.gd`、`tests/lighter.gd` |
| CR-226 | [角色由六個變十二個](CR-226-TWELVE-PLAYERS.md)（狀態：已上線，1.1.0-alpha.76） | 能力、技能、大招、頁面、對手編排 | 舊角色的能力、得分 | 無 | `tests/six.gd` |
| CR-227 | [教玩家用防守扇形，電腦不再死撞企定的人](CR-227-FAN-TOLD.md)（狀態：已上線，1.1.0-alpha.76） | 提示一句，電腦持球人的判斷 | 扇形、撞停、犯規的條件 | 無 | `tests/bb_tips.gd`、`tests/guard.gd` |
| CR-228 | [足球新手輔助](CR-228-A-HAND-FOR-BEGINNERS.md)（狀態：已上線，1.1.0-alpha.76） | 玩家的射門、搶截、盯防、衝刺，快速比賽隊友的等級 | 電腦的能力、強隊和球王級的手感 | 無 | `tests/fb_ease.gd` |
| CR-229 | [花式真的過人](CR-229-SKILL-BEATS-THE-MAN.md)（狀態：已上線，1.1.0-alpha.77） | 玩家的花式、對手中招的反應和特效 | 電腦的花式 | 無 | `tests/fb_ease.gd` |
| CR-230 | [十二人齊整](CR-230-TWELVE-IN-ORDER.md)（狀態：已上線，1.1.0-alpha.78） | 教學、對白、球衣、鏡頭、守擂打法、足球讓位 | 能力值、大招在比賽的效果 | 無 | `tests/lesson.gd`、`tests/travel.gd` |
| CR-231 | [看得清、踢得像](CR-231-CLEAR-PICTURES.md)（狀態：已上線，1.1.0-alpha.79） | 足球鏡頭、守擂踢法、讓位、頭球、入球重播，籃球接球後的花式 | 能力值、存檔 | 無 | `tests/fb_seen.gd`、`tests/fb_hold.gd`、`tests/rules.gd` |
| CR-232 | [手掣用得到選單](CR-232-CONTROLLER-MENUS.md)（狀態：已上線，1.1.0-alpha.80） | 選單的 A、B 按鈕 | 觸控、鍵盤、比賽 | 無 | `tests/pad_flow.gd`、`tests/hold_counters.gd` |
| CR-233 | [籃球一對一](CR-233-ONE-ON-ONE.md)（狀態：已上線，1.1.0-alpha.80） | 籃球主頁、對決頁、結算、存檔 | 比賽規則、能力值、足球 | 存檔多一項 `duel`，舊存檔照用 | `tests/duel.gd`、`tests/pages.gd` |
| CR-234 | [防守輔助](CR-234-DEFENCE-HELP.md)（狀態：已上線，1.1.0-alpha.81） | 玩家的防守、封阻、抄截；入門至好手三級的輔助；足球「盯人」被過後的跑法 | 電腦、兩個高難度的數值 | 舊重播和存檔照用 | `tests/hoop_ease.gd` |
| CR-235 | [球撞籃框、第一下運球、盆骨](CR-235-BALL-RING-HIPS.md)（狀態：已上線，1.1.0-alpha.82） | 籃球物理、運球起步、兩種運動的身體動畫 | 規則、能力值、介面 | 舊重播檔會走樣；存檔照用 | `tests/accept.gd`、`tests/pelvis.gd`、`tests/snapshot.gd` |
| CR-236 | [整套測試找到的問題](CR-236-WHOLE-SUITE.md)（狀態：已上線，1.1.0-alpha.83） | 籃球叫波的手勢、足球開波前的按鈕 | 規則、能力值、物理 | 舊重播和存檔不受影響 | `tests/bb_half.gd`、`tests/advice.gd`、`tests/fb_reel.gd`、`tests/fb_words.gd` |
| CR-237 | [搶籃板和封阻有導向](CR-237-BOARDS-AND-BLOCKS.md)（狀態：已上線，1.1.0-alpha.83） | 玩家的搶籃板、封阻、落點圈、封阻的手勢 | 電腦的能力、規則 | 舊重播會走樣；存檔照用 | `tests/hoop_ease.gd` |
| CR-238 | [足球街頭規則：儲花式、入一個走一個](CR-238-STREET-RULES.md)（狀態：已上線，1.2.0） | 足球約戰、比分下的顯示、離場的球員 | 普通比賽的規則、籃球 | 舊存檔照用；不入足球紀錄 | `tests/fb_street.gd`、`tests/fb_called.gd` |
| CR-239 | [籃球進階教學：搶籃板、封阻、防守](CR-239-DEFENCE-TRAINING.md)（狀態：已上線 `1.3.0`） | 主頁「教學」、三個練習、不停練 | 比賽規則、能力值、電腦 | 存檔多一項 `drill`，舊存檔照用 | `tests/bb_drill.gd` |
| CR-240 | [籃球「儲花式」](CR-240-BASKETBALL-TRICK-BANK.md)（狀態：已上線 `1.4.0`） | 快速比賽「規則 → 加分」 | 其他規則、手感、能力值、電腦 | `last.house` 多一個值，舊存檔照用 | `tests/bb_bank.gd` |
| CR-241 | [籃球「人人有份」](CR-241-EVERYBODY-SCORES.md)（狀態：隨 `1.5.0` 上線） | 快速比賽「規則 → 加分」、電腦在這條規則下的傳球和防守 | 其他規則、手感、能力值 | `last.house` 多一個值，舊存檔照用 | `tests/bb_share.gd` |
