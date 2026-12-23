# Project Street Kings（街頭王者）

原創 3D 動漫風 3v3 街頭籃球遊戲，離線單機。版本 `1.0.0-rc.11`；候選版，未經 Owner 最終驗收。

**試玩：** <https://penny323mo.github.io/street-kings/>（手機請打橫）

| 項目 | 狀態 |
|---|---|
| 可玩內容 | 教學、練習、1／2／3 人快速比賽、街頭之路十二關、守擂、成長、自創球員、挑戰、紀錄、重播、賽後拆解 |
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

投籃：按住起跳，指針到金色位置放手。設定內有單按輔助、左右反轉、按鍵大小及存檔碼。

Agent 必讀：[AGENTS.md](AGENTS.md)。規劃文件由 [Master Plan](docs/PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.2.md) 開始。
