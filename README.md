# Project Street Kings（街頭王者）

原創 3D 動漫風街頭籃球和街頭足球遊戲，3 對 3，離線單機，場地取材自澳門真實地點。版本 `1.2.0`（V1.0 之後的更新）。未經 Owner 最終驗收。

**試玩：** <https://penny323mo.github.io/street-kings/>（手機請打橫）

| 項目 | 狀態 |
|---|---|
| 街頭籃球 | 3 對 3、2 對 2、一對一；街頭之路、一對一對決、守擂、絕殺時刻、鬥射、挑戰、教學、練習 |
| 街頭足球 | 3 對 3 籠式足球；四個地區的比賽、一對一、技巧訓練、約戰（踢館、殘局、街頭規則） |
| 共用 | 十二名角色和自創球員、技能、成長、澳門街場地圖和自由走動、紀錄、重播、賽後拆解、存檔碼 |
| Web、macOS | 可建置及執行 |
| iPhone 原生 | 已輸出 Xcode 工程（`python3 tools/build.py ios`），未編譯；需要 Xcode 及簽署 |
| 真機、真人、獨立審核 | PENDING |

逐項驗證狀態：[docs/23-VERIFICATION-STATUS.md](docs/23-VERIFICATION-STATUS.md)。缺陷：[state/known-issues.md](state/known-issues.md)。

## 開始
```sh
python3 tools/build.py web macos      # 產物在 ../builds/
cd ../builds/site && python3 -m http.server 8766   # 開 http://localhost:8766
```
macOS：解壓 `../builds/macos/StreetKings.zip` 後開啟（未 notarize，首次要按右鍵「打開」）。工具版本見 `toolchain.lock`；測試見 [tests/README.md](tests/README.md)。

## 操作
| | 觸控 | 鍵盤 | 手掣 |
|---|---|---|---|
| 移動 | 左邊推桿 | WASD | 左桿 |
| 投籃／上籃／入樽、封阻、搶板 | 「投籃」按住再放手 | Space | X |
| 傳球、要球、抄截 | 「傳球」；上掃高吊、下掃地板 | J（U 高吊、M 地板） | A（加 LB／RB） |
| 花式 | 「花式」向四面掃 | 方向鍵 | 右桿 |
| 衝刺 | 「衝刺」 | Shift | RT |
| 防守、卡位、設擋 | 「防守」 | K | LT |
| 叫掩護 | 「掩護」 | L | Y |

足球的按鈕在同樣位置，按場面轉換：「射門」（搶波、即射）、「傳球」（叫波、鏟波）、「花式」、「衝刺」、「盯人」。

投籃：按住起跳，指針到金色位置放手。設定內有單按輔助、左右反轉、按鍵大小及存檔碼。

Agent 必讀：[AGENTS.md](AGENTS.md)。規劃文件由 [Master Plan](docs/PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.2.md) 開始。
