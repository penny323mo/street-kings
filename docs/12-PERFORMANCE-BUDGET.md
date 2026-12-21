# 12 — 效能預算

狀態：所有數字均為 **TARGET**。尚未有任何實測；不得引用為 benchmark。版本 0.1｜2026-12-22

## 1. 硬件基線（待 OD-02）
建議最低 iPhone 12（A14）：Godot 系統需求文件以 A14／iPhone 12 作 3D 專案「建議」級例子，以 A12／iPhone XR 作 Mobile renderer 最低例子（[System requirements](https://docs.godotengine.org/en/stable/about/system_requirements.html)）。這是引擎跑簡單專案的參考，不等於我們能達標。

## 2. Frame budget（原生 60 FPS，16.67 ms）

| CPU 項目 | TARGET ms | GPU 項目 | TARGET ms |
|---|---:|---|---:|
| Simulation：球員、接觸、規則 | 1.2 | Shadow | 1.5 |
| Ball solver | 0.4 | 角色＋outline | 4.0 |
| AI（攤分後） | 1.0 | 環境 | 3.0 |
| Animation＋IK（六人） | 3.0 | VFX、透明 | 1.2 |
| Rendering 提交 | 3.0 | Post、UI | 1.3 |
| UI、audio、其他 | 1.4 | | |
| **合計** | **10.0** | **合計** | **11.0** |

CPU 與 GPU 並行；兩者各留約 5–6 ms 給系統、溫度降頻及尖峰。

## 3. 總表

| 指標 | iPhone 原生 | iPhone Safari Web |
|---|---:|---:|
| FPS | 60 | 目標 60、可接受穩定 30 |
| P95／P99 frame time | ≤ 16.7／≤ 20 ms | ≤ 33.3／≤ 40 ms |
| > 33 ms hitch | ≤ 1 次／分鐘 | ≤ 3 次／分鐘 |
| Draw calls | ≤ 350 | ≤ 180 |
| 同屏 triangles | ≤ 450k | ≤ 180k |
| 骨（六人） | ≤ 6 × 75 | ≤ 6 × 45 |
| 貼圖記憶體 | ≤ 220 MB | ≤ 90 MB |
| 總記憶體 | ≤ 700 MB | WASM heap ≤ 256 MB |
| Cold start 至選單 | ≤ 5 s | 首次 ≤ 20 s（50 Mbps）、再訪 ≤ 8 s |
| 載入比賽 | ≤ 4 s | ≤ 8 s |
| 安裝／下載大小 | ≤ 350 MB | 傳輸 ≤ 40 MB |
| 輸入至可見回應 | ≤ 80 ms P95 | ≤ 120 ms P95 |
| 電量 | 30 分鐘 ≤ 12% | 只記錄 |

Web 記憶體目標保守，因 Godot 論壇有約 300 MB 以上被 iOS 重載的個人報告（UNVERIFIED，[例](https://forum.godotengine.org/t/game-crashes-randomly-on-ios-devices-html-export/114043)）。

## 4. 策略

| 策略 | 決定 |
|---|---|
| Physics tick 60、球 240 substep | 固定，不受畫質影響 |
| AI 10 Hz，錯開 | 平均每 tick 只處理一人 |
| Animation LOD | 遠處隊友 IK 降至只剩手腳接觸；觀眾 10–15 Hz |
| Frustum culling | 引擎內建 |
| Occlusion culling | 不預設：單一開放球場收益細 |
| Texture | ASTC（iOS）；Web 按 For Mobile／For Desktop 匯出，檢查大小 |
| Instancing | 觀眾、圍欄、道具用 MultiMesh |
| Object pooling | 只限粒子、聲音、腳印 |
| Dynamic resolution | 3D scale 0.65–1.0，UI 維持原生 |
| Shader | 限制 variants；原生預編譯，Web 載入時預熱 |
| FPS cap | 預設 60；省電 30；不在 v1 追 120 |

## 5. 畫質等級

| | Performance | Balanced（預設） | Quality |
|---|---|---|---|
| 3D scale | 0.70 | 0.85 | 1.0 |
| Shadow | blob＋1024 | 1536 | 2048 |
| 角色 LOD | LOD1/2 | LOD1、特寫 LOD0 | LOD0/1 |
| Outline | 外輪廓 | 完整 | 完整＋衣紋 |
| MSAA | 關或 2× | 2× | 4× |
| 觀眾 | 4＋billboard | 8 | 12 |
| Spring bones | 髮 1 鏈 | 髮 | 髮＋衣 |

Adaptive：以 5 秒 P95 判斷，逐級下降並最少停留 60 秒；iOS thermal state 為 serious 時先降解像度，再降 shadow。**Gameplay simulation 不變。** 玩家可鎖定畫質。

## 6. 量度方法
1. Release build、真機、充電線拔除、亮度 50%、室溫記錄、通知關閉。
2. Xcode Instruments／Metal HUD 與遊戲內 PerfMonitor 對照。
3. 固定 replay 三段：開放空間、六人擠籃底、入樽特效；另加實戰。
4. 記錄首 5 分鐘及最後 5 分鐘。30 分鐘、60 分鐘 soak 各一次；記錄 thermal、P95／P99、記憶體、電量、崩潰。
5. 60 分鐘後記憶體較第 5 分鐘上升 ≤ 5%；最後 5 分鐘 P95 仍須達標。
6. Mac、Editor、Simulator 結果只可用於找 regression，不可作 iPhone 證據。

## 7. P1 早期試算
先做「效能替身場景」：一名候選角色複製六份、完整骨架及 IK、outline、一盞陰影燈。它比等到 P4 更早回答 60 FPS 是否合理。未達標時按次序減：outline → 角色 triangle → shadow → 解像度 → spring／IK。
