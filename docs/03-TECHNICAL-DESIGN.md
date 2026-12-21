# 03 — 技術設計與選型

狀態：PROPOSED DESIGN｜版本 0.1｜查閱日期 2026-12-22

## 1. 選型結論

| 項目 | 建議 | 信心 |
|---|---|---|
| 引擎 | **Godot 4.7.2-stable（標準版，非 .NET）**，Phase 1 出口重評 4.8.x | 高 |
| 語言 | GDScript，全面 static typing；警告視為錯誤 | 高 |
| 原生 renderer | Mobile（iOS 用 Metal） | 高 |
| Web renderer | Compatibility（WebGL 2.0） | 高：別無選擇 |
| 球物理 | 自訂 solver（`07`） | 中高，P1 驗證 |
| 其他物理 | Jolt，只作裝飾 | 高 |
| Web threading | Single-threaded | 高 |
| GDExtension | 預設禁止；僅 profile 證明必要並另備 Web 方案時，以 ADR 批准 | 高 |
| 測試框架 | GUT 或 gdUnit4，P1-T01 選定 | 中 |

## 2. 引擎比較

| 準則 | Godot 4.7.x | Unity 6.x | Unreal 5.x |
|---|---|---|---|
| 授權成本 | MIT，無分成 | Personal 上限為年收入／資金 US$200K；Pro 約 US$2,310／年／席 | 產品累計首 US$1M 免費，其後 5% |
| iPhone 3D | 可行，成熟度較低 | 最成熟 | 可行但偏重 |
| iPhone 瀏覽器 | 官方支援 WebGL2，效能明顯低於原生 | 可行 | 不再有官方 Web 目標（UNVERIFIED，按類型知識） |
| 動畫 | 原生 IK 自 4.6；沒有內建 motion matching | 強，籃球素材最多 | 最強，有 motion matching |
| 16 GB Mac | 輕 | 中 | 重 |
| AI agent 維護 | **最佳**：scene、resource、腳本均為文字；CLI 易自動化 | 中：YAML 可讀但 GUID／meta 易壞 | 差：Blueprint 及資產為 binary |
| 素材生態 | 小 | 最大；非 Restricted 資產 EULA 以 Licensed Product 為範圍 | 大（Fab 標準授權不限引擎） |

來源：[Unity 價格](https://unity.com/products)、[Unreal 授權](https://www.unrealengine.com/license)、[Unity Asset Store EULA](https://unity.com/legal/as-terms)、[Fab EULA](https://www.fab.com/eula)。

**推理：** 主要開發者是 AI agent，且 Web 為強制目標、主機只有 16 GB，這三項都有利 Godot。Godot 的真正弱點是動畫工具與 iOS 3D 實績；兩者都能在 P1 以小成本驗證。Unity 是唯一合理的後備，觸發條件見 §9。Simulation 層不依賴 scene tree，屆時規則與測試向量可移植，但 GDScript 本身要重寫。

## 3. 為何不立即採用 4.8
4.8-stable 於 2026-12-10 發布，至今 12 日（VERIFIED FACT：[GitHub releases](https://github.com/godotengine/godot/releases)）。

- 對我們有用：Compatibility 支援 decal、Web sample audio 修正、AnimationNode signal、[Trail3D](https://godotengine.org/releases/4.8/)。
- 已有未關閉的 4.8 regression 報告，直接相關者包括 Compatibility 法線貼圖瑕疵（[#126719](https://github.com/godotengine/godot/issues/126719)）、Metal 每幀約 0.85 ms 同步成本（[#126383](https://github.com/godotengine/godot/issues/126383)）、threaded loading deadlock（[#126500](https://github.com/godotengine/godot/issues/126500)）。這些是使用者報告，未由我們重現。
- 4.7 仍在支援期。

建議：P1 以 4.7.2 開始；P1 出口 gate 在同一套測試上對比當時最新 4.8.x，通過才一次過升級。若 Phase 1 批准時 4.8.1 已發布並修正上述問題，Owner 可直接改選（OD-01）。

## 4. 語言

| | GDScript | C# | GDExtension（C++／Rust） |
|---|---|---|---|
| iOS | 支援 | 實驗性 | 支援，須為 iOS 編譯 |
| **Web** | 支援 | **Godot 4 不支援**（[官方文件](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)） | 須為 Web 另行編譯，並需 cross-origin isolation headers |
| 判斷 | 採用 | 排除 | 保留為最後手段 |

GDScript 較慢，但熱點有限：六人 AI、球 solver、IK 由引擎執行。預算見 `12`。

## 5. Renderer 差異的實際影響

| 功能 | Mobile（iOS） | Compatibility（Web） | 我們的處理 |
|---|---|---|---|
| FXAA／SMAA | 有 | 無 | Web 用 MSAA 2× 或 render scale |
| SSAO | 無 | 有 | 兩邊都**不用**，AO 烘焙入貼圖／lightmap |
| 自訂 `CompositorEffects` | 有 | 無 | 不依賴 |
| Normal／roughness buffer | 無 | 無 | Outline 用 inverted hull，不用螢幕空間法 |
| Particle trails、DoF | 有 | 無 | 球軌跡用自製 ribbon mesh；特寫不靠 DoF |
| Ubershader／pipeline 預編譯 | 有 | 無 | Web 載入畫面預先繪製所有 material |
| 色彩精度 | RGB10A2 | RGBA8 | 避免大面積暗部漸變 |

來源：[Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)、[Pipeline compilations](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)。

兩個 renderer 觀感不會完全一致。原生版是品質標準，Web 有自己的基準截圖，不以 Web 結果拉低原生版。

## 6. iOS 工具鏈
- 需 macOS＋完整 Xcode＋export templates。**目前本機只有 Command Line Tools，沒有 Xcode**（VERIFIED FACT）；Xcode 屬 P1 前置安裝，需 Owner 批准及預留內置 SSD 空間（目前可用約 64 GiB）。
- 由 2026-04-28 起，上傳 App Store Connect 須使用 Xcode 26 或以上及 iOS 26 SDK（[Apple](https://developer.apple.com/news/upcoming-requirements/)）。
- iOS Simulator 只支援 Compatibility renderer，不能用於驗證正式畫面；真機是唯一依據。
- 免費 Apple 帳戶可真機測試，但 provisioning 7 日到期；TestFlight 及上架須加入 Apple Developer Program，每年 US$99。

## 7. Blender → Godot
1. `.blend` 原檔放 `source-assets/`，不直接放入 `game/`。
2. 以 Blender CLI 腳本匯出 GLB：統一單位、軸向、骨名；角色與動作分開。
3. 匯入設定使用 BoneMap 至 `SkeletonProfileHumanoid`；動作抽出為 `AnimationLibrary`。
4. 驗證器輸出：骨名、三角形、材質數、clip 長度、接觸標記、授權 ID。
5. 任何一項失敗不得進入 `game/assets/`。

Blender 尚未安裝，版本於 P1-T00 固定。

## 8. AI agent 可維護性要求
- 單一腳本 ≤ 400 行；一個 class 一個責任。
- Scene 盡量細，避免多人同改一個 `.tscn`。
- 所有核心規則可用 `godot --headless` 測試。
- 調校值只存在 `Resource`，不可散落程式內。
- 錯誤有代碼，log 有 tick 及 seed。

## 9. 改用後備引擎的條件
以下任何一項在 P1 兩輪針對性修正後仍成立，就停止並交 Owner 決定，而不是自行轉引擎：
- iPhone 基線在 P1 測試場景（一人＋球＋球場，再加五個複製角色）無法達 60 FPS P95，且瓶頸在引擎層。
- `AnimationTree`＋IK 無法達到 `06` §3 的接觸標準，瓶頸在引擎而非素材。
- iOS export 有阻斷性缺陷而沒有可行 workaround。
