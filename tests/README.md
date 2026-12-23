# 測試

一個指令跑全部：`tests/all.sh`（約 80 秒）。發行前：`tests/all.sh --long`（約 40 分鐘）。任何失敗都以非 0 結束；紀錄在 `../builds/test-logs/`。

| 檔案 | 內容 |
|---|---|
| `tools/gdcheck.sh` | 編譯全部 GDScript |
| `unit.gd` | 球物理、投籃、確定性、重播、規則、操作反應 |
| `accept.gd` | `docs/02` 可自動量度的驗收標準；`GAP` 表示未達標而已登記在 known-issues，不算通過 |
| `accept.py` | 45 格命中率（90 萬球）、100 萬球穿透測試 |
| `rules.gd` | 獨立裁判：只看公開狀態，重新推算比分、時鐘、clear、反應時間、球的連續性 |
| `physics.gd` | 騰空路徑、起跳屈膝、滯空時間、球的重力、三分角度、傳球速度（CR-025） |
| `free_court.gd` | 練習場：入球不停波、執波、陪練（CR-025） |
| `realism.gd` | 能力、身材、防守、跌倒、擋拆選擇、終結動作、大招、邊線（CR-026）；分兩部分並行，`-- body`、`-- shots` |
| `features.gd` | 自創球員、存檔碼、投籃輔助、賽後拆解、可重跑檔案、AI 讀習慣 |
| `leak.gd` | 連續 60 場開關，物件及記憶體不可持續增加 |
| `webkit_match.cjs` | 桌面 WebKit 以觸控事件打完一場（人手執行，要看截圖；不是 iPhone） |
| `shot_live.gd` | 只畫落葉，檢查有沒有葉被拉成橫貫畫面的線（KI-53）；要開視窗，人手執行，約 20 秒 |
| `l10n.gd` | 中英文字串齊全、參數一致、量度文字闊度不超出框 |
| `app_defects.gd` | 審查所得缺陷的回歸測試：存檔、返回去向、守擂、觸控 |
| `feel.gd` | Owner 試玩回報（KI-24）的回歸測試：輕按射球、動作後接射、籃網、接球手勢、畫質選擇 |
| `play_depth.gd` | CR-020：入樽／上籃選擇、翻球、連招、投籃判定、大招、籃網特寫；分五部分並行，`-- 1` 至 `-- 5` |
| `accept_sim.gd` | 十項模擬需求的情境驗收 |
| `quality.gd` | 自動畫質：以模擬幀時間測試升降（不是真機量度） |
| `flow.gd` | 真實 UI：所有畫面、所有角色進入所有模式、整場比賽 |
| `anim_contact.gd` | 1,500 秒比賽的腳滑、觸球、關節跳動 |
| `after_basket.gd` | 入球之後的球（CR-038）：籃網托住球、由人接住再傳出、不會自己飛上去、多快重新開球 |
| `steps.gd` | 腳步（CR-037）：重心在踩地的鞋底之上、沒有腳懸空、跑步的步頻、離地時間和腳滑 |
| `calm.gd` | 電腦球員的發力（CR-039）：0.4 秒內推、煞反覆三次的次數，原地來回走的次數 |
| `gear.py` | 球員的鞋和球衣（CR-036）：鞋形、滾邊、裂紋、頸部皮膚、三角形數量；不需要任何套件 |
| `spectacle.gd` | 大升級的球場、籃架、特效、氣氛（CR-028 A–E）：設備、對比度、每種事件一個特效、關閉後全部消失 |
| `plays.py`、`plays.gd` | 新動作（CR-028 F1–F6）：空中接力、補籃、勾手、傳球、接球、封阻的成功率和路徑；三十場 AI 比賽合計有沒有真的用到 |
| `hype.gd` | 氣勢及街頭規則（CR-028 G1、G2）：重複遞減、不影響射球、每條規則的分數、AI 有否遵守、標準模式不變 |
| `arc.gd` | 一場波的起承轉合（CR-029）：場長及舊存檔、賽點、絕殺慢鏡、完場重播與原賽逐 tick 相同、一按跳過、結果先存檔 |
| `combo.gd` | 花式接射波、接上籃是否連貫（CR-029 D3）：11 款花式，經真人觸控輸入 |
| `anatomy.py`、`anatomy.gd` | 逐幀檢查關節角度、手臂及球有沒有穿過身體（CR-027）；四個種子並行，`seconds=` 設定每個種子的秒數 |
| `accept_ai.py`、`accept_ai.gd` | 電腦判斷、擋拆、協防、性格、默契及花式攻防的驗收（SIMULATED）；各部分並行，`matches=` 設定 006 場數 |
| `sim_stats.py`、`ai_ladder.py`、`balance.py` | AI 對 AI：完場率、難度階梯、分隊及戰術平衡（SIMULATED） |
| `mutants.py` | 在副本植入缺陷，確認測試會捉到 |
| `assets.py`、`docs.py`、`web.mjs` | 素材授權及雜湊、文件追蹤、Web 載入器 |
| `repro.gd` | 重跑一個 `.skb` 匯出檔到指定 tick |

`godot` = `../tools/godot/Godot.app/Contents/MacOS/Godot`；GDScript 測試用 `godot --headless --path game -s ../tests/<檔案>`。
