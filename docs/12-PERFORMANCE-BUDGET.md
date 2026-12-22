# 12 — 效能預算

狀態：所有數字均為 **TARGET**。尚未有任何實測；不得引用為 benchmark。版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22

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
| FPS | **60**（不變） | 目標 60；穩定 30 為 **PENDING**（OD-12），未批准前不算通過 |
| Presentation interval | 60 FPS 目標：P95、P99 的 `k` 均等於 `m`（下表） | 60 模式同左；30 模式同樣以 `k = m` 判斷，m 按 30 FPS 計 |
| Late frame | ≤ 1 次／分鐘 | ≤ 3 次／分鐘 |
| Hitch time ratio | ≤ 0.3 ms/s | 60 模式 ≤ 0.9；30 模式 ≤ 0.9 ms/s |
| 停頓 > 250 ms（無 lifecycle 事件） | 0 | 0 |
| CPU／GPU time P95 | 各 ≤ 16.7 ms；目標見 §2 | 記錄 CPU；GPU 視乎瀏覽器能否量度 |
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

### Frame pacing 定義
v0.1 用「> 33 ms」作卡頓，完美 30 FPS 的 33.33 ms 每分鐘會被算作 1,800 次；而 60 Hz 顯示的正常 16.67 ms 加少許量度誤差亦會超過 16.7 ms。改用顯示週期計算：

- `V`＝顯示刷新週期（display refresh interval）；`T`＝目標幀時間（target frame interval）；`m = T ÷ V`，m 必須為整數。

| 目標 | 60 Hz 顯示 | 120 Hz 顯示 | P95／P99 合格 |
|---|---:|---:|---|
| 60 FPS（T 16.67 ms） | m = 1 | m = 2 | k = 1；k = 2 |
| 30 FPS（T 33.33 ms） | m = 2 | m = 4 | k = 2；k = 4 |

- `Δ`＝相鄰兩幀實際**上屏**時間差；`k = max(1, round(Δ ÷ V))`。
- **Late refreshes：** `max(0, k − m)`；大於 0 即一次 late frame。原生 60 FPS 在 60 Hz 顯示時，門檻仍是每分鐘 1 次，沒有放寬；在 120 Hz 顯示時，遲一個 8.33 ms 週期亦計一次，比 60 Hz 更嚴。
- **Hitch duration：** `max(0, k − m) × V`；ratio＝總和 ÷ 前景活動秒數。提早一幀的負數**不可抵銷**另一幀的延遲：16.7／50 ms 交替序列的平均正確，但每個遲幀都要計。概念與 Apple 的 [hitch rate（ms/s）](https://developer.apple.com/documentation/xcode/understanding-hitches-in-your-app) 相同；Apple 以 ≤ 10 ms/s 為 good，本作目標更嚴。
- **背景：** 有 `suspend`／`resume` 事件的間隔排除並另外計數；恢復後首 500 ms 單獨報告。沒有事件的長間隔**一律算停頓**，不可事後剔除。

| 量 | 意義 | 來源 |
|---|---|---|
| Presentation interval | 玩家看到的節奏；唯一用作 pacing gate | 原生 Instruments／Metal HUD；Web 以 `requestAnimationFrame` 時戳近似 |
| CPU time | Simulation、AI、提交的工作量 | PerfMonitor、Instruments |
| GPU time | Shader、fill rate | Metal HUD；引擎計時只作參考 |

CPU 8 ms 不代表沒有掉幀，presentation 穩定亦不代表有餘量，所以三者分開記錄。量度精度：時戳誤差須 < V÷4（60 Hz 為 4.2 ms，120 Hz 為 2.1 ms）；達不到時結果無效。1 ms 解析度在 60 Hz 驗算中沒有誤判。

**可變刷新率（VRR）的限制**
- ProMotion iPhone 的刷新週期會變，系統可不按 app 要求的幀率執行；超過 60 Hz 需在 Info.plist 加入 `CADisableMinimumFrameDurationOnPhone`，低電量模式會限於 60 Hz（S 級來源：[Apple ProMotion 說明的第三方摘要](https://github.com/duraidabdul/FrameRateRequest)；Apple 原頁本輪未直接讀到）。
- `V` 不固定時，`k` 的整數化沒有意義：在 120 Hz 格上，4.2 ms 的滑動會被進位成一次 8.33 ms late。因此必須同時保存每幀原始上屏時戳，並報告 `max(0, Δ − T)`（容差 1 ms）及實際 `V` 分佈。
- 驗收時要求固定 60 FPS（min = max = preferred = 60）；若 log 顯示 `V` 仍在變，該次以原始 lateness 判定，不可用 `k` 判通過。
- 每份報告須列明裝置、顯示模式、低電量模式、`V` 及量度工具。Web 的 `requestAnimationFrame` 時戳只是近似，不能證明真正上屏時刻。

以下為合成序列，只驗證指標，不是裝置成績。R2 版 [`pacing.py`](evidence/phase0-r2/calc/pacing.py) 另以四種組合各測穩定、遲一格、40 次遲格、400 ms 停頓、有／無事件背景及早遲交替，共 27 組，全部符合預期。

| 合成序列（R1 輸出，60 Hz） | 舊 > 33 ms／分 | Late／分 | Hitch ms/s | 判定 |
|---|---:|---:|---:|---|
| 穩定 60 | 0 | 0 | 0 | 通過 |
| 穩定 30（±0.4 ms） | 1,648 | 0 | 0 | 30 模式通過 |
| 60，每分鐘漏 1 幀 | 1.0 | 1.0 | 0.28 | 剛好通過 |
| 60，每分鐘漏約 40 幀 | 39.6 | 39.6 | 10.99 | 失敗 |
| 30，每分鐘遲 3 幀 | 1,647 | 3.0 | 0.83 | 30 模式剛好通過 |
| 30，一次 400 ms 停頓 | 1,639 | 1.0 | 6.07 | 失敗 |
| 30，20 秒背景，有事件 | 1,649 | 0 | 0 | 通過，另記 1 次背景 |
| 30，20 秒空白，無事件 | 1,237 | 0.75 | 250 | 失敗 |
| 16.7／50 ms 交替的「平均 30」 | 900 | 900 | 250 | 失敗 |
| 120 Hz 屏上穩定 60 | 0 | 0 | 0 | 通過 |

以上改動為 CR-005、CR-018，待 Owner 批准。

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
5. 60 分鐘後記憶體較第 5 分鐘上升 ≤ 5%；最後 5 分鐘仍須符合 §3 pacing gate。
6. Mac、Editor、Simulator 結果只可用於找 regression，不可作 iPhone 證據。

## 7. P1 早期試算
先做「效能替身場景」（P1-T23，正式量度在 P1-T15）：一名候選角色複製六份、完整骨架及 IK、outline、一盞陰影燈。它比等到 P4 更早回答 60 FPS 是否合理。未達標時按次序減：outline → 角色 triangle → shadow → 解像度 → spring／IK。
