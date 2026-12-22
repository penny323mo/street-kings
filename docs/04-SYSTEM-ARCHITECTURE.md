# 04 — 系統架構

狀態：PROPOSED DESIGN｜版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22

## 1. 高層架構
核心決定：**Simulation 與 Presentation 分開**。Simulation 是普通資料與純邏輯，不 import 任何 Node；Presentation 讀 snapshot 來顯示。

```mermaid
flowchart TB
  subgraph App
    GS[GameStateManager]
    SAVE[SaveService]
    PLAT[PlatformService]
    ASSET[ContentCatalog]
  end
  subgraph Control
    INPUT[InputAdapter<br/>touch / pad / keyboard]
    AI[AIController]
    REPIN[ReplayInput]
    NET[NetworkInput<br/>未來]
  end
  subgraph Simulation
    MS[MatchSimulation]
    PS[PlayerSim: motor, action, stamina]
    BA[BallAuthority + BallSolver]
    CON[ContactResolver]
    RULE[RuleEngine]
    EV[EventBuffer]
  end
  subgraph Presentation
    CHAR[CharacterView: animation + IK]
    BALLV[BallView]
    CAM[CameraDirector]
    HUD[MatchHUD]
    AUD[AudioDirector]
    VFX[VfxDirector]
  end
  subgraph Tooling
    LOG[TraceRecorder]
    DBG[DebugOverlay]
    PERF[PerfMonitor]
  end
  INPUT & AI & REPIN & NET -->|PlayerIntent| MS
  MS --> PS & BA & CON & RULE
  PS & BA & RULE --> EV
  MS -->|snapshot| CHAR & BALLV & CAM & HUD & AI
  EV --> AUD & VFX & HUD & LOG & CAM
  GS --> MS
  ASSET --> MS & CHAR
  SAVE --> GS
  PLAT --> INPUT & SAVE & PERF
  MS --> DBG
```

## 2. 依賴規則

```mermaid
flowchart LR
  Presentation --> Simulation
  Control --> Simulation
  App --> Simulation
  App --> Presentation
  Simulation --> Data
  Presentation --> Data
  Tooling --> Simulation
```

- `Simulation` 只可依賴 `Data` 及基本數學；不可引用 Node、SceneTree、Input、Time、全域 RNG。
- `Presentation` 不可寫入 Simulation。
- 自動化檢查：靜態掃描 `game/sim/` 內禁用 symbol（P1-T01）。

## 3. Tick 關係

```mermaid
sequenceDiagram
  participant P as _physics_process 60 Hz
  participant S as MatchSimulation
  participant B as BallSolver 240 Hz
  participant R as _process（render）
  P->>S: tick(intents)
  S->>S: 1 輸入 → 2 動作 → 3 移動/接觸
  S->>B: 4 substeps
  B-->>S: 接觸、穿框事件
  S->>S: 5 按 TOI 排序 → 6 Scoring → 7 BallAuthority 仲裁
  S->>S: 8 RuleEngine 判決 → 9 MatchState 提交 → 10 事件/snapshot
  R->>R: 以 alpha 內插上一與目前 snapshot
  R->>R: Animation → IK → Ball view → Camera
```

- Simulation 由 60 Hz physics tick 驅動；hitch 時每 render frame 最多補 4 tick，之後減慢遊戲而不跳步，並記錄。
- Animation phase＝`action_elapsed_ticks + alpha`，不自行累積時間。
- 持球時 BallView 最後跟隨 IK 後的手掌；自由時跟隨內插 snapshot。切換時容許的視覺差 ≤ 2 cm，最多 3 個 render frame 消化；超過即記 `WARN_VIEW_GAP` 並視為 simulation／metadata 錯誤，**不可以平滑掩蓋**。驗收 build 可關閉平滑。
- Slow motion／hit stop 只影響 presentation 或全體 simulation time scale；在多人模式只准前者。

## 4. Scene tree

```text
Main (Node)
├─ AppRoot
│  ├─ ScreenHost            # 主選單、設定
│  └─ MatchHost
│     ├─ MatchRunner        # 唯一驅動 MatchSimulation
│     ├─ CourtView          # 可替換場地 scene
│     ├─ Players
│     │  └─ CharacterView ×6
│     ├─ BallView
│     ├─ CameraDirector
│     ├─ AudioDirector / VfxDirector
│     ├─ MatchHUD (CanvasLayer)
│     └─ DebugOverlay       # 非 release build
└─ Autoload：PlatformService、SaveService、ContentCatalog（只此三個）
```

## 5. 目錄

```text
repo/
├─ game/                # Godot 工程根（P1 才初始化）
│  ├─ app/  sim/  control/  ai/  presentation/  ui/
│  ├─ data/             # .tres：角色、動作、規則、調校
│  ├─ assets/           # 已核准 runtime 素材
│  ├─ shaders/  scenes/  debug/
├─ tests/               # unit / integration / sim / golden
├─ tools/               # 匯出、驗證、storage check
├─ web/                 # Vercel root；public/ 只放 build 產物
├─ docs/  state/  .github/
```

## 6. 資料模型

| Resource | 主要欄位 | 驗證 |
|---|---|---|
| `CharacterData` | id、名稱 key、position、body、attributes、archetype、traits、signature_actions、ai_personality、visual_id | 屬性 25–99；預算不超上限；id 唯一 |
| `BodyData` | height_m、mass_kg、wingspan_m、capsule_radius、reach_m、skeleton_scale | 範圍；reach 與 height 比例 |
| `ActionData` | id、startup/active/recovery、cancel_rules、stamina、clip_set、contact_markers | 幀數為正；marker 在長度內 |
| `ActionClipData` | clip_ref、duration、events、palm_positions、root_curve、mirror | 與 clip 實際長度相差 ≤ 1f |
| `ShotProfile` | 基礎 σ、角度偏移、spin、perfect/good window | |
| `BallPhysicsData`、`RuleSetData`、`AIProfile`、`PlayData`、`CourtData`、`QualityProfile` | 見對應規格 | |
| `AssetRecord` | asset_id、source、license、checksum | release 內不可有 UNVERIFIED |

所有 Resource 有 `schema_version` 及穩定 `id`。存檔只引用 id，不引用路徑。

執行期資料：`PlayerState`、`BallState`、`MatchState`、`PlayerIntent`、`SimEvent`，均可序列化為 snapshot。

## 7. Event flow
`SimEvent {tick, seq, type, possession_id, actors, payload}`，例如 `SHOT_RELEASED`、`RIM_HIT`、`BLOCK`、`BASKET`、`POSSESSION_CHANGED`。單向：Simulation 產生，其他系統消費。消費者不可要求 Simulation 等待。跨系統不使用全域 signal bus；由 `MatchRunner` 每 tick 派送一個有序 buffer。

## 8. 動作狀態機

```mermaid
stateDiagram-v2
  [*] --> LOCOMOTION
  LOCOMOTION --> STARTUP: 合法 intent
  STARTUP --> ACTIVE
  ACTIVE --> RECOVERY
  ACTIVE --> STARTUP: cancel window
  RECOVERY --> STARTUP: buffered action
  RECOVERY --> LOCOMOTION
  LOCOMOTION --> AIRBORNE: 跳投/上籃/籃板/阻攻
  AIRBORNE --> LANDING
  LANDING --> LOCOMOTION
  STARTUP --> REACTION: 受撞/失位
  ACTIVE --> REACTION
  LOCOMOTION --> REACTION
  REACTION --> LOCOMOTION
```

## 9. 系統規格與 Ownership Matrix

| 系統 | 擁有（唯一寫入） | 輸入 | 輸出 | 依賴 | 失敗處理 |
|---|---|---|---|---|---|
| GameState | app 畫面、session | UI、lifecycle | 啟停 match | Save、Catalog | 回主選單並顯示代碼 |
| MatchState | 時鐘、分數、進攻隊、clear 狀態、match phase | tick、RuleEngine 判決 | snapshot | RuleEngine | watchdog 強制 check ball |
| RuleEngine | **無狀態**；純函式 | 已排序 events、RuleSet、MatchState 唯讀 | 判決：有效、分值、得分隊、違例 | 無 | 未知事件：開發版停 tick，發行版忽略並 log |
| Player Controller | `PlayerIntent` | touch、AI、replay | intent | Input abstraction | 失去來源 → AI 接管／中立 |
| Character Motor | 位置、速度、facing、重心 | intent、BodyData | motion state | Contact | 非有限值 → 回上一有效值 |
| Action／Skill | action、phase、冷卻、體力扣減 | intent、ActionData | action events | Motor | 非法動作拒絕，給 UI 原因 |
| BallAuthority | 球狀態、owner、possession_id、shot_id、dribble phase | claims、solver contacts | 球事件 | BallSolver | 見 `07` §4 |
| BallSolver | 自由球位置與速度 | state、colliders | contacts | 無 | `ERR_BALL_INVALID` |
| Shooting／Passing | 無持久狀態 | action、context | 初速、診斷 | Ball data | 無解則拒絕出手 |
| Collision／Contact | 分離向量 | 六人 capsule | contact events | 無 | 迭代上限後接受殘差並 log |
| Scoring | armed、score latch（唯一寫入者） | solver crossing、`DUNK_RELEASE_LEGAL` 事件 | `HOOP_CROSSING`、`HOOP_FROM_BELOW`；**不改分數** | BallSolver | latch 防重複；`ERR_RIM_PENETRATION` |
| AI Decision | 每人意圖、記憶 | perception | intent、解釋 | TeamTactic | 超時 → 沿用上次；> 0.5 s → 回防／落位 |
| Team Tactic | 角色、play | blackboard | assignments | 無 | 退回 spread／man |
| Animation／IK | 骨架姿勢 | snapshot、ClipData | sockets | 無 | 缺 clip → 指定 fallback，開發版顯示紅標 |
| Camera | 鏡頭 transform | snapshot、events | view | 無 | 目標缺失 → 固定半場鏡 |
| Input Abstraction | 控制映射、gesture | OS events | intent | Platform | touch cancel → 釋放所有按鍵 |
| UI | 畫面狀態 | snapshot | UI command | — | 不可影響比賽 |
| Audio／VFX | voice、particle pool | events | — | — | 缺素材則靜默並 log |
| Character／Equipment data | 不可變定義 | Resource | — | Catalog | 驗證失敗不載入 |
| Progression | 玩家成長 | match result | profile | Save | 交易式更新 |
| Save | 存檔檔案 | profile | slot | Platform | §11 |
| Replay／Debug | trace | intents、events | 重播 | — | 版本不符則拒絕 |
| Performance | 計時、quality tier | frame data | tier 建議 | Platform | 只可改 presentation |
| Asset Management | 載入 handle | id | resources | Catalog | 缺必要素材 → 不開賽 |
| Networking Interface | 無（未來） | — | intent／snapshot | — | P8 前沒有實作 |

## 10. Data Authority Matrix

| 資料 | 權威 | 可讀 | 不可作為來源 |
|---|---|---|---|
| 球位置（自由） | BallSolver | 全部 | BallView |
| 球位置（在手） | BallAuthority＋clip metadata | 全部 | 渲染後骨架 |
| 球位置（運球空中） | BallSolver；owner 仍屬運球者 | 全部 | 動畫、IK |
| 球權 | BallAuthority | 全部 | Animation、AI、UI |
| 分數、時間 | MatchState（按 RuleEngine 判決） | HUD、AI | HUD 文字、Scoring 自行加分 |
| 出手時刻 | ActionState；判級用 `t_event`（`09` §4） | 動畫、音效 | Animation event、render frame 編號 |
| 調校值 | Data resources | Simulation | 腳本常數 |
| 玩家 profile | SaveService | UI、Progression | UI 暫存 |
| 需求狀態 | `docs/02` | 全部 | 對話紀錄 |

## 11. 存檔
- `profile.json`＋checksum；寫入流程：temp → flush → 讀回驗證 → 將舊檔轉為 `.bak` → rename。保留兩代。
- `save_version` 整數；逐版 migration `n → n+1`，每一步有 fixture 測試；不支援降版，遇較新版本以唯讀方式拒絕並保留原檔。
- 損毀：讀 `.bak`；兩者皆壞 → 將壞檔改名保留，開新 profile 並告知玩家。
- Web：`user://` 對應 IndexedDB，可能被瀏覽器清除；提供匯出／匯入存檔碼。存檔時機：比賽完結、設定改變、進入背景。
- iOS：進入背景時立即保存 profile；比賽中途以 snapshot 保存，只作同 build 恢復。

## 12. 錯誤處理
1. 開發版：不變量失敗即停 tick，輸出 snapshot 及最近 600 tick 輸入。
2. 發行版：回復到上一有效狀態或 check ball，不崩潰，寫本機診斷檔。
3. 錯誤碼格式 `ERR_<AREA>_<NAME>`；每碼在 `11` 有測試或豁免理由。
4. 不靜默吞錯；同一錯誤每場最多顯示一次。

## 13. 延伸點
新角色、動作、規則、球場、AI profile、play：只加資料。新輸入來源：實作 `IntentSource`。新平台：`PlatformService`。Networking：以 `IntentSource` 及 snapshot 序列化接入。

不預先建立 plugin 系統、ECS、腳本 DSL 或通用 event sourcing 平台。

## 14. 技術債控制
- 每個 Phase 預留約 15% 工作量清理。
- `known-issues.md` 每項有到期 gate；過期即阻擋出口。
- 腳本 > 400 行、autoload > 3 個、循環依賴 → CI 失敗。
- Prototype 分支不得合併為 production；要保留的部分按 spec 重寫並測試。

## 15. 過度工程化自評
保留 sim／view 分離、intent、事件與 trace，因為測試、重播、AI、Web 都即時用得着。刻意不做：ECS、rollback、dedicated server、mod 支援、通用技能編輯器。
