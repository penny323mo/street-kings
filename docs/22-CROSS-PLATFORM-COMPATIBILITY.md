# 22 — 跨平台兼容

版本 0.2（R1 修訂，PROPOSED）｜2026-12-22。`計劃` 不等於已支援。

| 項目 | iPhone 原生 | iPhone Safari | macOS | Windows | iPad | Android（未來） |
|---|---|---|---|---|---|---|
| 優先級 | P0 | P0（試玩） | P1 | P1 | P1 | P3 |
| Renderer | Mobile／Metal | Compatibility／WebGL2 | Mobile／Metal | Mobile／D3D12 或 Vulkan | Mobile／Metal | Mobile／Vulkan，Compatibility fallback |
| 輸入 | Touch、pad | Touch | Pad、鍵鼠 | Pad、鍵鼠 | Touch、pad | Touch、pad |
| Haptic | 有 | 不假設 | Pad | Pad | 視型號 | 視型號 |
| 音訊 | Stream＋effects | Sample，無 effects | 全 | 全 | 全 | 全 |
| 存檔 | App container | IndexedDB，可能被清 | `user://` | `user://` | App container | `user://` |
| 發行 | TestFlight／App Store | Vercel protected | Notarized app | Zip／Steam | 同 iPhone | Play |
| 簽署 | Apple | — | Developer ID | 可選 code signing | Apple | Keystore |
| 測試層級 | 每 milestone | 每個 preview | P1 起 | P3 起 | P4 起 | P8 後研究 |

## 規則
1. 同一 data、simulation、AI 及 save schema。不同平台只替換 `PlatformService`、renderer 設定、quality profile 及輸入映射。
2. 浮點結果不保證跨 CPU、compiler、WASM 完全相同。Replay 標註平台及 build；跨平台只容許「觀看錄下的 snapshot」，不承諾由 input 重算一致。
3. 不同長寬比：以 19.5:9 為主，支援 4:3 至 21:9；gameplay 可見範圍不可因寬屏取得明顯優勢，多人模式將固定水平範圍。
4. 色彩、陰影、抗鋸齒容許不同；球、框、防守手位的可見性不可不同。
5. 30 FPS Web 與 60 FPS 原生的投籃窗口以毫秒計。Release 時刻採用 `t_event`（`09` §4）；若平台不能提供可靠 timestamp，記錄誤差上限並把投籃 timing gate 列為 PENDING，不可放寬窗口。
6. 每個支援平台須有真機證據才可由「計劃」改為「SUPPORTED」。

## Phase 覆蓋
| Phase | 必須運行 |
|---|---|
| P1 | iPhone 原生、iPhone Safari、macOS |
| P2–P3 | 同上＋Windows smoke |
| P4–P5 | 同上＋iPad、Windows 完整場 |
| P7 | 全部發行目標 |

目前本機沒有 Xcode、Godot、Blender；所有平台狀態均為 **NOT TESTED**。
