# 15 — Requirements Traceability Matrix

版本 0.2-R2（PROPOSED）｜2026-12-22｜97 項需求。與 `02-MASTER-REQUIREMENTS.md` 由同一份資料產生：`evidence/phase0-r2/gen/`。

「Evidence」一欄目前表示**所需**證據等級；除 Phase 0 基礎設施外沒有任何證據存在。P2–P8 的細 task 會在該 Phase 前重新基線化。

| Requirement | Pri | Phase | Specification | Architecture | Task | Test | Evidence 需要 | Review | Owner |
|---|---|---|---|---|---|---|---|---|---|
| REQ-CORE-001 核心樂趣獨立於養成 | P0 | P2、P3 | 00 §2; 11 §6 | GameState | P2-T12, P3-T14 | TC-CORE-001 | E4、E5 | PENDING | PENDING |
| REQ-CORE-002 完整 3v3 半場比賽 | P0 | P3 | 01 §1 | MatchState | P3-T01, P3-T12 | TC-CORE-002 | E1、E2、E4 | PENDING | PENDING |
| REQ-CORE-003 資料化規則引擎 | P0 | P2 | 01 §1 | RuleEngine | P2-T07 | TC-CORE-003 | E1 | PENDING | PENDING |
| REQ-CORE-004 Clear ball | P0 | P2 | 01 §1 | RuleEngine | P2-T07 | TC-CORE-004 | E1 | PENDING | PENDING |
| REQ-CORE-005 固定控制一名球員 | P0 | P3 | 01 §2 | PlayerController | P3-T02 | TC-CORE-005 | E1、E4 | PENDING | PENDING |
| REQ-CORE-006 無球深度 | P0 | P3 | 01 §5 | PlayerController,TeamTactic | P3-T06 | TC-CORE-006 | E2、E4 | PENDING | PENDING |
| REQ-CORE-007 攻防技巧深度 | P0 | P2 | 01 §4 | ActionState | P2-T02, P2-T11 | TC-CORE-007 | E1、E4 | PENDING | PENDING |
| REQ-CORE-008 體力取捨 | P1 | P2 | 01 §6 | ActionState | P2-T02 | TC-CORE-008 | E1 | PENDING | PENDING |
| REQ-CORE-009 角色屬性受壓縮 | P0 | P2 | 01A §1 | CharacterData | P2-T10, P3-T11 | TC-CORE-009 | E1 | PENDING | PENDING |
| REQ-CORE-010 六名原創角色 | P1 | P4 | 01A §6 | CharacterData | P4 WBS | TC-CORE-010 | E4 | PENDING | PENDING |
| REQ-CORE-011 Tutorial 及 Practice | P1 | P5 | 01 §8 | GameState | P5 WBS | TC-CORE-011 | E4 | PENDING | PENDING |
| REQ-CORE-012 Hold the Court 守場 | P1 | P5、P6 | 00 §6 | GameState,TeamTactic | P5/P6 WBS | TC-CORE-012 | E2、E4 | PENDING | PENDING |
| REQ-CORE-013 Career Mode | P2 | P6 | 01 §9 | Progression | P6 WBS | TC-CORE-013 | E1、E4 | PENDING | PENDING |
| REQ-CORE-014 自創角色與成長 | P1 | P5 | 01A §4–5 | Progression | P5 WBS | TC-CORE-014 | E1 | PENDING | PENDING |
| REQ-PHYS-001 自訂籃球 solver | P0 | P1 | 07 §2–3 | BallSolver | P1-T05, P1-T06 | TC-PHYS-001 | E1、E2、E5 | PENDING | PENDING |
| REQ-PHYS-002 框、板碰撞及防穿透 | P0 | P1 | 07 §3 | BallSolver | P1-T05 | TC-PHYS-002 | E1 | PENDING | PENDING |
| REQ-PHYS-003 幾何計分及 latch | P0 | P1 | 07 §4; 11 §2 | Scoring,RuleEngine,MatchState | P1-T05 | TC-PHYS-003 | E1 | PENDING | PENDING |
| REQ-PHYS-004 單一球權 authority | P0 | P1 | 07 §4 | BallAuthority | P1-T07, P1-T20 | TC-PHYS-004 | E1、E2 | PENDING | PENDING |
| REQ-PHYS-005 釋放連續性 | P0 | P1 | 07 §4,6 | BallAuthority | P1-T07, P1-T10, P1-T11, P1-T12, P1-T13 | TC-PHYS-005 | E1、E4 | PENDING | PENDING |
| REQ-PHYS-006 Hybrid 投籃模型 | P0 | P1、P2 | 07 §5 | Shooting | P1-T11, P2-T10 | TC-PHYS-006 | E1、E2、E5 | PENDING | PENDING |
| REQ-PHYS-007 傳球及攔截 | P0 | P3 | 07 §7 | Passing | P1-T20（預檢）, P3-T03 | TC-PHYS-007 | E1、E2 | PENDING | PENDING |
| REQ-PHYS-008 阻攻、抄截、爭球 | P0 | P2 | 07 §4 | BallAuthority | P2-T04, P2-T05 | TC-PHYS-008 | E1 | PENDING | PENDING |
| REQ-PHYS-009 角色移動及接觸 | P0 | P1、P2 | 07 §8 | CharacterMotor | P1-T04, P2-T03 | TC-PHYS-009 | E1、E4 | PENDING | PENDING |
| REQ-PHYS-010 運球彈道 | P0 | P1 | 07 §6 | BallAuthority | P1-T10 | TC-PHYS-010 | E1、E4 | PENDING | PENDING |
| REQ-ANIM-001 標準 humanoid pipeline | P0 | P1 | 06 §2,4 | Animation | P1-T02, P1-T03 | TC-ANIM-001 | E1、E4 | PENDING | PENDING |
| REQ-ANIM-002 時序由資料主導 | P0 | P1 | 06 §2 | ActionState,Animation | P1-T08 | TC-ANIM-002 | E1 | PENDING | PENDING |
| REQ-ANIM-003 掌球接觸 | P0 | P1 | 06 §3; 07 §6 | Animation,BallAuthority | P1-T09, P1-T10, P1-T21 | TC-ANIM-003 | E1、E3、E4、E5 | PENDING | PENDING |
| REQ-ANIM-004 腳步 grounding | P0 | P1 | 06 §3 | Animation | P1-T08, P1-T09 | TC-ANIM-004 | E1、E4 | PENDING | PENDING |
| REQ-ANIM-005 動作取消及銜接 | P0 | P1、P2 | 06 §2–3 | Animation | P1-T08, P2-T02 | TC-ANIM-005 | E1、E4 | PENDING | PENDING |
| REQ-ANIM-006 跳投 | P0 | P1 | 06 §3 | Animation,Shooting | P1-T11 | TC-ANIM-006 | E1、E3、E4 | PENDING | PENDING |
| REQ-ANIM-007 上籃 | P0 | P1 | 06 §3 | Animation | P1-T12 | TC-ANIM-007 | E1、E4 | PENDING | PENDING |
| REQ-ANIM-008 入樽觸框 | P0 | P1 | 06 §3; 07 §5 | Animation,Shooting | P1-T13 | TC-ANIM-008 | E1、E3、E4、E5 | PENDING | PENDING |
| REQ-ANIM-009 MVP 動作覆蓋 | P0 | P3 | 06 §5 | Animation | P3-T09 | TC-ANIM-009 | E1、E4 | PENDING | PENDING |
| REQ-ANIM-010 雙人接觸反應 | P1 | P2 | 06 §3 | Animation | P2-T09 | TC-ANIM-010 | E4 | PENDING | PENDING |
| REQ-AI-001 統一 intent | P0 | P2 | 08 §1 | AIDecision | P2-T08 | TC-AI-001 | E1 | PENDING | PENDING |
| REQ-AI-002 有限感知 | P0 | P2 | 08 §2 | AIDecision | P2-T08 | TC-AI-002 | E1、E5 | PENDING | PENDING |
| REQ-AI-003 進攻空間及跑位 | P0 | P3 | 08 §4 | TeamTactic | P3-T04 | TC-AI-003 | E1、E2、E4 | PENDING | PENDING |
| REQ-AI-004 Utility 決策可解釋 | P0 | P2、P3 | 08 §3 | AIDecision | P2-T08, P3-T04 | TC-AI-004 | E1、E5 | PENDING | PENDING |
| REQ-AI-005 擋拆攻防 | P0 | P3 | 08 §4–5 | TeamTactic | P3-T05 | TC-AI-005 | E2、E4 | PENDING | PENDING |
| REQ-AI-006 團隊防守 | P0 | P3 | 08 §5 | TeamTactic | P3-T07 | TC-AI-006 | E1、E2 | PENDING | PENDING |
| REQ-AI-007 籃板及不群聚 | P0 | P2、P3 | 08 §5,8,10 | TeamTactic | P2-T06, P3-T08 | TC-AI-007 | E1、E2 | PENDING | PENDING |
| REQ-AI-008 攻守轉換 | P0 | P3 | 08 §8 | TeamTactic | P3-T08 | TC-AI-008 | E1 | PENDING | PENDING |
| REQ-AI-009 五級難度 | P1 | P3、P5 | 08 §6 | AIDecision | P3-T10 | TC-AI-009 | E1、E5 | PENDING | PENDING |
| REQ-AI-010 個性 | P1 | P3 | 08 §7 | AIDecision | P3-T10 | TC-AI-010 | E1、E4 | PENDING | PENDING |
| REQ-AI-011 AI 決策可視化 | P0 | P2 | 08 §9 | Debug | P2-T08 | TC-AI-011 | E2、E5 | PENDING | PENDING |
| REQ-AI-012 讀取習慣的對手 | P2 | P6 | 08 §6; 00 §6 | TeamTactic | P6 WBS | TC-AI-012 | E1、E4 | PENDING | PENDING |
| REQ-AI-013 隊友默契 | P2 | P5、P6 | 01 §10 | TeamTactic | P5/P6 WBS | TC-AI-013 | E1、E4 | PENDING | PENDING |
| REQ-AI-014 籃底不拖延 | P1 | P6 | 08 §3 | AIDecision | CR-035 | TC-AI-014 | E1 | 模擬達標 | — |
| REQ-ART-001 Art Bible 核准 | P0 | P4 | 05 | — | P4 WBS | TC-ART-001 | E4、E5 | PENDING | PENDING |
| REQ-ART-002 角色正式品質 | P0 | P4 | 05 §2,6 | CharacterView | P4 WBS | TC-ART-002 | E1、E3、E4 | PENDING | PENDING |
| REQ-ART-003 Toon shader 雙 renderer | P0 | P1 | 05 §4 | CharacterView | P1-T03, P1-T15 | TC-ART-003 | E3、E4 | PENDING | PENDING |
| REQ-ART-004 正式球場 | P0 | P4 | 05 §8 | CourtView | P4 WBS | TC-ART-004 | E3、E4 | PENDING | PENDING |
| REQ-ART-005 VFX 可讀性 | P1 | P4 | 05 §7; 09 §6 | Vfx | P4 WBS | TC-ART-005 | E4 | PENDING | PENDING |
| REQ-ART-006 素材授權紀錄 | P0 | P1 | 10 §5,7 | AssetManagement | P1-T02 | TC-ART-006 | E1、E5 | PENDING | PENDING |
| REQ-ART-007 角色自訂 | P2 | P5、P6 | 01A §5 | Equipment | P5/P6 WBS | TC-ART-007 | E1、E4 | PENDING | PENDING |
| REQ-INPUT-001 輸入抽象 | P0 | P1 | 09 §1–3 | InputAbstraction | P1-T04 | TC-INPUT-001 | E1 | PENDING | PENDING |
| REQ-INPUT-002 iPhone 觸控佈局 | P0 | P1 | 09 §1–2 | InputAbstraction | P1-T19, P1-T14 | TC-INPUT-002 | E3、E4 | PENDING | PENDING |
| REQ-INPUT-003 投籃 hold-and-release | P0 | P1 | 09 §4 | InputAbstraction,Shooting | P1-T11, P1-T14, P1-T21 | TC-INPUT-003 | E1、E3、E4 | PENDING | PENDING |
| REQ-INPUT-004 動作 buffer 及 queued intent | P1 | P1、P2 | 01 §4; 09 §2.1 | ActionState | P1-T10, P2-T02 | TC-INPUT-004 | E1 | PENDING | PENDING |
| REQ-INPUT-005 Controller 與鍵鼠 | P1 | P2 | 09 §3 | InputAbstraction | P2-T01 | TC-INPUT-005 | E3、E4 | PENDING | PENDING |
| REQ-INPUT-006 自訂及輔助操作 | P1 | P5 | 09 §1,8 | InputAbstraction | P5 WBS | TC-INPUT-006 | E3、E4 | PENDING | PENDING |
| REQ-UI-001 比賽 HUD | P0 | P3 | 09 §1 | UI | P3-T13 | TC-UI-001 | E1、E4 | PENDING | PENDING |
| REQ-UI-002 穩定比賽鏡頭 | P0 | P1 | 09 §5 | Camera | P1-T14 | TC-UI-002 | E1、E3、E4 | PENDING | PENDING |
| REQ-UI-003 選單流程 | P1 | P5 | 09 §7 | UI | P5 WBS | TC-UI-003 | E1、E4 | PENDING | PENDING |
| REQ-UI-004 無障礙 | P1 | P5、P7 | 09 §8 | UI | P5/P7 WBS | TC-UI-004 | E1、E4 | PENDING | PENDING |
| REQ-UI-005 本地化 | P2 | P7 | 09 §8 | UI | P7 WBS | TC-UI-005 | E1、E4 | PENDING | PENDING |
| REQ-UI-006 Tape 賽後拆解 | P2 | P5 | 00 §6 | Replay,UI | P5 WBS | TC-UI-006 | E2、E4 | PENDING | PENDING |
| REQ-AUDIO-001 球及動作聲音同步 | P0 | P1 | 09 §6 | Audio | P1-T15 | TC-AUDIO-001 | E2、E3、E4 | PENDING | PENDING |
| REQ-AUDIO-002 Web 音訊路徑 | P0 | P1 | 09 §6; 19 §2 | Audio,Platform | P1-T16 | TC-AUDIO-002 | E3 | PENDING | PENDING |
| REQ-AUDIO-003 音樂、觀眾與混音 | P1 | P4 | 09 §6 | Audio | P4 WBS | TC-AUDIO-003 | E4 | PENDING | PENDING |
| REQ-PERF-001 iPhone 原生 60 FPS | P0 | P1、P4 | 12 §2–3 | Performance | P1-T19, P1-T23, P1-T15, P4 WBS | TC-PERF-001 | E3、E5 | PENDING | PENDING |
| REQ-PERF-002 長時間穩定 | P0 | P4 | 12 §6 | Performance | P4 WBS | TC-PERF-002 | E3 | PENDING | PENDING |
| REQ-PERF-003 輸入延遲 | P0 | P1 | 12 §3 | Performance | P1-T15 | TC-PERF-003 | E3 | PENDING | PENDING |
| REQ-PERF-004 畫質等級 | P1 | P4 | 12 §5 | Performance | P4 WBS | TC-PERF-004 | E1、E3 | PENDING | PENDING |
| REQ-PERF-005 記憶體、大小、載入 | P0 | P1、P5 | 12 §3 | AssetManagement | P1-T15, P1-T16 | TC-PERF-005 | E1、E3 | PENDING | PENDING |
| REQ-SAVE-001 版本化安全存檔 | P0 | P5 | 04 §11 | Save | P5 WBS | TC-SAVE-001 | E1 | PENDING | PENDING |
| REQ-SAVE-002 存檔不含平台路徑 | P1 | P5 | 04 §11 | Save | P5 WBS | TC-SAVE-002 | E1、E3 | PENDING | PENDING |
| REQ-SAVE-003 App lifecycle | P0 | P1、P5 | 04 §11 | Platform,Save | P1-T14, P5 WBS | TC-SAVE-003 | E3 | PENDING | PENDING |
| REQ-SAVE-004 Web 存檔持久提示 | P1 | P5 | 19 §6 | Save,Platform | P5 WBS | TC-SAVE-004 | E1、E3 | PENDING | PENDING |
| REQ-SAVE-005 原始素材獨立備份 | P0 | P1 | 21 §3–4 | AssetManagement | P1-T00, P4 WBS | TC-SAVE-005 | E1、E5 | PENDING | PENDING |
| REQ-NET-001 合理預留連線 | P1 | P2 | Master §17 | NetworkingInterface | P2-T13 | TC-NET-001 | E1 | PENDING | PENDING |
| REQ-NET-002 線上原型 | P3 | P8 | Master §17 | NetworkingInterface | P8 WBS | TC-NET-002 | E2、E3、E5 | PENDING | PENDING |
| REQ-NET-003 AI 接替離線玩家 | P3 | P8 | Master §17 | PlayerController | P8 WBS | TC-NET-003 | E1 | PENDING | PENDING |
| REQ-QA-001 可重播 simulation | P0 | P1 | 11 §3 | Replay | P1-T07 | TC-QA-001 | E1、E2 | PENDING | PENDING |
| REQ-QA-002 Trace 及 evidence bundle | P0 | P1 | 11 §3 | Replay,Debug | P1-T17 | TC-QA-002 | E2、E5 | PENDING | PENDING |
| REQ-QA-003 需求追蹤 | P0 | P0 | 02; 15 | — | P0-T03 | TC-QA-003 | E1、E5 | PENDING | PENDING |
| REQ-QA-004 自動測試 gate | P0 | P1 | 11 §1–2 | Debug | P1-T01 | TC-QA-004 | E1、E5 | PENDING | PENDING |
| REQ-QA-005 獨立審核 | P0 | P0、P1、P2、P3、P4、P5、P6、P7 | 13 §5 | — | P0-T06, P1-T22, 各 Phase gate | TC-QA-005 | E5 | PENDING | PENDING |
| REQ-WEB-001 Web／原生共用 gameplay | P0 | P1 | 19 §3 | Platform | P1-T16 | TC-WEB-001 | E1、E3 | PENDING | PENDING |
| REQ-WEB-002 iPhone Safari 可玩 | P0 | P1 | 19 §8 | Platform | P1-T16 | TC-WEB-002 | E3、E4 | PENDING | PENDING |
| REQ-WEB-003 不可變版本及 cache | P0 | P1 | 19 §5 | Platform | P1-T16 | TC-WEB-003 | E1、E3 | PENDING | PENDING |
| REQ-WEB-004 受控 Preview pipeline | P1 | P1 | 20 | — | P1-T18 | TC-WEB-004 | E1、E5 | PENDING | PENDING |
| REQ-WEB-005 Build identity | P0 | P1 | 19 §5; 20 §3 | Platform | P1-T01 | TC-WEB-005 | E1、E3 | PENDING | PENDING |
| REQ-STOR-001 外置 SSD 身份核對 | P0 | P0 | 16 §4 | — | P0-T01, P1-T00 | TC-STOR-001 | E1 | PENDING | PENDING |
| REQ-STOR-002 大型素材政策 | P0 | P0 | 18 | AssetManagement | P0-T02 | TC-STOR-002 | E1 | PENDING | PENDING |
| REQ-GOV-001 Private GitHub 基線 | P0 | P0 | 17 | — | P0-T02 | TC-GOV-001 | E1 | PENDING | PENDING |
| REQ-GOV-002 Vercel 只連結不部署 | P0 | P0 | 20 §2 | — | P0-T04 | TC-GOV-002 | E1 | PENDING | PENDING |
| REQ-GOV-003 Phase 授權閘 | P0 | P0 | 13 §4 | — | P0-T05 | TC-GOV-003 | E5 | PENDING | PENDING |

## 覆蓋檢查規則
1. 每項需求最少有一個 spec、task、test、AC 及 evidence 等級。
2. 每個 P1 task 必須引用最少一項需求（見 `13`）。
3. 需求作廢時保留編號並標 `WITHDRAWN`，不可重用。
4. 改變 AC 後，舊 evidence 自動失效，須重新驗證。

## 原指令章節覆蓋
| 指令 | 交付位置 |
|---|---|
| §0 治理 | AGENTS、`13`、`17` |
| §1 願景 | `00` |
| §2 平台與技術 | `03`、`22`、ADR |
| §3 玩法 | `01` |
| §4 角色 | `01A` |
| §5 物理 | `07` |
| §6 動畫 | `06` |
| §7 AI | `08` |
| §8 美術 | `05` |
| §9 素材 | `10`、`18` |
| §10 操作鏡頭 | `09` |
| §11 模式 | `01` §8–10 |
| §12 架構 | `04` |
| §13 多人 | Master 第 17 章 |
| §14 效能 | `12` |
| §15 QA | `11` |
| §16 SDD | `02`、`13`、本文件 |
| §17 Roadmap | `13` |
| §18 成本風險 | `13` §8、`14`、Master 第 23 章 |
| §19 交接 | AGENTS、`state/`、`13` §6 |
| §20–22 交付與自審 | Master、`reviews/` |
| Amendment §2–§9 | `16`–`22` |
| Amendment §11 | `evidence/PHASE-0-INFRASTRUCTURE.md` |
