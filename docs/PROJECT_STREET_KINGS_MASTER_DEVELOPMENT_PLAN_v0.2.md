# Project Street Kings — Master Development Plan v0.2，Revision R2

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

| | |
|---|---|
| 日期 | 2026-12-22 |
| 階段 | Phase 0 R2；只限規劃修訂、離線驗算及 private GitHub 同步 |
| 狀態 | R2 SUBMITTED FOR REVIEW；v0.1 及 R1（`736e7ed`）的 verdict 均為 REWORK |
| 取代 | [v0.1](PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.1.md)（保留作歷史，不再使用） |
| 修訂依據 | [R2 Finding Resolution](reviews/PHASE-0-R2-FINDING-RESOLUTION.md)、[R1 Finding Resolution](reviews/PHASE-0-R1-FINDING-RESOLUTION.md)、[Change Requests](change-requests/README.md) |
| 作者 | AI agent（Claude Opus 5.6），一個 session |
| 審核 | Owner 批准及 Independent Re-review 均為 PENDING |

本文件是統一索引及決策摘要；細節以連結文件為準。遇到矛盾時的優先次序：Owner 決定 → `02` 需求 → 專項規格 → 本文件。

**狀態標籤**：VERIFIED FACT＝已讀到一手來源或本機核對；OWNER CONFIRMED；PROPOSED DESIGN；TECHNICAL ASSUMPTION；ESTIMATE；REQUIRES PROTOTYPE；UNVERIFIED；BLOCKED。未標明的設計內容一律是 PROPOSED DESIGN。

---

## 01. Executive Summary

**建議：CONDITIONAL GO，只限 Phase 1。** 核心軟件技術可行；最大疑問不是程式，而是三件事：籃球動作素材、六名 anime 角色的品質成本，以及無獎勵時是否好玩。

- **做甚麼：** 離線、固定控制一名球員的 3v3。先 1v1，後 3v3，最後才做正式美術及內容。
- **引擎：** Godot 4.7.2、typed GDScript。4.8 剛發布 12 日，等 G1 再評。
- **球：** 自訂解析式 solver；出手前計誤差，出手後只受物理支配。
- **動畫：** AnimationTree＋接觸 metadata＋IK＋小幅 warp；不做 motion matching。
- **AI：** Utility 加三人 tactician，與玩家共用同一輸入介面。
- **平台：** iPhone 原生是品質基準；Safari Web 是 Owner 試玩通道，效能目標另訂。
- **P1：** 一名角色在真 iPhone 上完成運球、換手、跳投、上籃、入樽，同時用六角色替身測 60 FPS。
- **時間：** Owner 每週 8 小時計，P1 約 6／11.5／29 週；到 MVP 約 30／53／103 週，若其餘動作清理未計入則為 32／65／148 週（ESTIMATE，首六個 clip 後重估）。
- **現金：** P1 可為 US$0，另加上架時的 Apple 年費 US$99。正式角色品質很可能要數千美元；A、B 方案未必能達到 Premium 目標。

**R1 最重要的改正：** 籃框 torus 半徑、入樽容差、換手時間線、30 FPS 卡頓定義、P1 真機建置次序，以及 private repo 無法使用平台審批。另發現 v0.1 投籃公式在 45 個目標格全部過易。

必須先處理的決定見第 27 章 P1 阻擋集合。

## 02. Product Vision
最高原則：移除所有養成後，單場仍值得再玩。G2 及 G3 會在沒有任何獎勵的 build 上驗證。詳見 [00](00-PROJECT-VISION.md)。

## 03. Market & Reference Analysis
手機 3v3 已有大型免費對手；2026 年亦有 premium 街頭籃球推出，評價屬中等。這證明類型存在需求，也證明不能靠題材取勝。本作避開授權球星、連線規模和抽卡。未取得可信收入數據，市場規模為 UNVERIFIED。詳見 [00 §5](00-PROJECT-VISION.md)。

## 04. Unique Selling Points
1. **默契：** 隊友改變預期與落位，不加能力值。
2. **守場：** 連勝時，對手針對你的公開習慣調整。
3. **Tape：** 以真實 trace 解釋一至三個關鍵回合。

原創性在於三者與固定單人控制的組合，不聲稱每個元素均為業界首創。

## 05. Core Gameplay Design
以重心與空間為核心。花式只懲罰站錯重心的防守者，不能憑空「破防」。首輪 frame data、反制和取消見 [01 §4](01-GAME-DESIGN-DOCUMENT.md)。

## 06. Full Game Design Document
[01](01-GAME-DESIGN-DOCUMENT.md)。與 FIBA 的主要分別：2／3 分、3–5 分鐘、入球後直接 check、減少罰球、黃金入球加時。

## 07. Character & Progression Design
[01A](01A-CHARACTERS-AND-PROGRESSION.md)。五個位置、六名原創角色、21 項屬性、受限制的成長。離線驗算中，6.9 m 空位時評分 50 的 perfect 為 90.6%，高於評分 85 的 good 77.4%；兩者絕對值均高於新設計目標，須在 P1-T11 重新校準。

## 08. Physics Architecture
[07](07-PHYSICS-SPEC.md)。重要發現：若以拋物線公式求初速，但用 60 Hz 普通 Euler 積分，外線球會低約 9.6 cm。因此求解及積分必須使用同一模型。R1 把 torus 中心線改為 0.234 m，改用 time-of-impact 碰撞，並列出事件優先表、權責及必須成功的計分正例。R2 以真正越過時刻判定 armed，計分不再受計算頻率影響，並加入 pending shot 規則。

## 09. Animation Architecture
[06](06-ANIMATION-SPEC.md)。Clip metadata 主導接觸時刻，simulation 不等待 animation event。球離手時間可跨越 clip：換手約 23 ticks 才回手，身體動作可先完成。最小 P1 集為 22 clips。

## 10. AI Architecture
[08](08-AI-SPEC.md)。五級難度只改感知、反應、選擇和溝通；反應下限 200 ms。三個完整回合在 R2 再次重算，以向量方式檢查起步、減速、停定、轉向、身體距離、傳球時間及攔截。

## 11. Art Direction
[05](05-ART-BIBLE.md)。首個正式球場建議為澳門舊區街場。七個球場願景保留，但 P4 只做一個。

## 12. Asset Research & Licensing
[10](10-ASSET-REGISTRY.md)。CC0 骨幹可用；免費籃球 mocap 有兩個有價值來源，AN-03 原作者頁已讀，容許個人及商業免費使用；包內條款、Web 分發及 AI training 未明。Mixamo 官方 FAQ 由 Independent Reviewer 直接讀取，確認可用於製作遊戲（作者自己仍是 HTTP 403）；可提取 Web 資料包及 AI training 未有答案，維持不採用。沒有下載任何素材。

## 13. Engine & Technology Selection
[03](03-TECHNICAL-DESIGN.md) 及 [ADR](adr/README.md)。Unity 是唯一合理後備，條件是 G1 證明瓶頸在 Godot。

## 14. UI/UX & Mobile Controls
[09](09-INPUT-AND-UX.md)。Floating stick＋四個主要按鍵；球未回手時按鍵排入 queued intent；半場鏡頭保持方向，不因球權反轉。

## 15. Software Architecture
[04](04-SYSTEM-ARCHITECTURE.md)。Simulation 與畫面分離；只有三個 autoload；不使用 ECS、外部 BT 或通用網絡框架。

## 16. Performance Engineering
[12](12-PERFORMANCE-BUDGET.md)。全部為 TARGET。Pacing 以顯示週期計，30 與 60 FPS 分開；Safari 穩定 30 仍為 PENDING。P95／P99 按 m＝T÷V 定義，涵蓋 60／120 Hz；可變刷新率須附原始時戳。P1 就用六角色替身測試，不等正式美術。

## 17. Multiplayer Extension Strategy

### 現在保留
| 項目 | 原因 |
|---|---|
| `PlayerIntent` | AI、重播及遠端輸入共用；現在已有用途 |
| 固定 60 Hz tick、seed streams | 測試及重播需要 |
| 可序列化 snapshot、possession_id | 除錯、恢復及日後 reconciliation |
| Simulation 不依賴 presentation | 可作 headless 測試，日後亦可在 server 執行 |

### 可以完全延後
帳戶、room、matchmaking、ranking、rollback、server fleet、anti-cheat client、host migration。

### 技術判斷
- **模式：** 競技採用 server-authoritative。Client 立即預測自己移動和動作；遠端人物用約 100 ms interpolation；球在 release、catch、block 等權威事件後 reconciliation。
- **Input replication：** 每 tick 編號，附最近數 tick 作冗餘；server 確認最後處理的 tick。
- **Lag compensation：** Steal／block 可用有限回看，建議上限約 100 ms；過多會令持球者覺得被隔空抄走。
- **Physics sync：** 不傳每 substep；傳球狀態、起點、速度、spin、時間，週期性用 snapshot 修正。自訂 solver 令這較可行，但**不等於**跨平台 bit-identical。
- **延遲容忍：** 80 ms RTT 以下為設計目標；80–150 ms 須加預測與寬容；> 150 ms 不應承諾同等 Ranked 品質。全部 REQUIRES PROTOTYPE。
- **Reconnection：** Server 發 snapshot；斷線者先由 AI 接替。Host migration 不用於 server-authoritative Ranked；private room 若採 host 模式，首版直接結束或重開。
- **Anti-cheat：** 不信任 client 的命中、位置或體力；server 重算並限制 input rate。不使用 kernel driver。
- **Replay：** 線上以 server events 及 snapshots 為準，不依賴跨裝置重算。
- **瀏覽器：** Godot Web 沒有 raw UDP／ENet；需 WebSocket 或 WebRTC，會影響是否與原生互通。

### 可能重構
球的預測及接觸寬容、hit stop、AI 執行位置、角色動畫修正、Web 傳輸、安全的 profile storage。Godot Physics 或 Jolt 都不應被假定為跨平台 deterministic。

### 成本
沒有玩家數、地區或 server profile，不能誠實估月費。公式為：`同時比賽數 ÷ 每 vCPU 可運行比賽數 × 區域單價 + 流量 + matchmaking + 監察 + 人力`。P8 必須先量度每場 CPU 和 bandwidth，再取三個 provider 報價。

## 18. Testing & Validation
[11](11-TEST-STRATEGY.md)。測試通過和好玩是兩個獨立 gate。

## 19. SDD Governance Framework
[13 §2–6](13-MASTER-IMPLEMENTATION-PLAN.md)、[17](17-GIT-WORKFLOW.md)、[AGENTS](../AGENTS.md)。

## 20. Requirements Traceability Matrix
[02](02-MASTER-REQUIREMENTS.md) 共 97 項；[15](15-TRACEABILITY-MATRIX.md) 由同一資料產生。P0 有 69 項，看似偏多；意思是「所屬 Phase 的出口必需」，不代表全部同時做。審核時應挑戰能否降級。

## 21. Complete Development Roadmap
[13 §1 及 §7](13-MASTER-IMPLEMENTATION-PLAN.md)。

## 22. Detailed Phase 1 Task Breakdown
[13 §7 P1](13-MASTER-IMPLEMENTATION-PLAN.md)：24 個 tasks（T00–T23）、46 條直接依賴，附依賴矩陣、需求、完成檢查及 Owner 時間。P1-T18 部署另需授權，不屬 G1。

## 23. Resource & Cost Estimation

| 項目 | A 免費優先 | B 低預算 | C Premium indie |
|---|---:|---:|---:|
| 素材已列項目 | US$0 | US$115–305 | US$7,000–20,200，**未包括**自訂捕捉／動畫師報價 |
| Apple Program | US$99／年 | US$99／年 | US$99／年 |
| Steam（可選） | US$100／app | 同 | 同 |
| GitHub | 免費額內 US$0 | US$0 | 視 LFS |
| Vercel | 內部非商業試玩：待條款決定 | 同 | Pro 開發者席位 US$20／月 |
| 獨立備份碟／雲端 | 未報價 | 未報價 | 未報價 |
| 品質判斷 | 足夠 P1–P3 | 改善動作 | 最有機會達正式角色目標 |

- 來源：[Apple](https://developer.apple.com/programs/whats-included/)、[Steam](https://partner.steamgames.com/doc/gettingstarted/appfee)、[Vercel Hobby／Pro](https://vercel.com/docs/plans/hobby)。素材 C 是未經報價的 ESTIMATE。
- App Store 數碼商品佣金為 30%，合資格 Small Business Program 為 15%，部分地區不同。
- Owner 工時及日曆估算見 [13 §8](13-MASTER-IMPLEMENTATION-PLAN.md)。Agent 主要成本是修正輪次和 context，不是打字時間；P1 後以實際數據重估。
- 沒有批准任何支出。

## 24. Risk Register
[14](14-RISK-REGISTER.md)：28 項、recovery、stop triggers。

## 25. Project Continuity & Handover
[AGENTS](../AGENTS.md)、[state/current](../state/current.md)、[13 §6](13-MASTER-IMPLEMENTATION-PLAN.md)、[21](21-BACKUP-AND-RECOVERY.md)。

## 26. Open Questions
見下表 C。此外：目標發行地區、Owner 可否參與動作拍攝、是否有五名以上外部測試者、希望遊戲長期為個人項目或以公司名義發行。

## 27. Owner Decisions Required

**本表是唯一來源。** 表 I、`docs/13`、`state/next-actions.md` 只引用編號。全部 PENDING。

| ID | 決定 | 建議 | 最遲時點 |
|---|---|---|---|
| OD-01 | 引擎版本 | Godot 4.7.2，G1 重評 4.8.x | **P1 前** |
| OD-02 | iPhone 型號及最低基線 | 以 Owner 現有手機為 P1 基準；最低暫定 iPhone 12 | **P1 前** |
| OD-03 | 得分制 | 2／3 分 | P2 前 |
| OD-04 | 控制模式 | A，保留 A+ fallback | P2 前 |
| OD-05 | 正式角色製作及預算 | 六個 clip 及 P1 工時出來後才定；先取報價 | P4 前 |
| OD-06 | 商業模式 | Premium 或試玩＋一次解鎖；無抽卡 | P5 前 |
| OD-07 | Vercel Hobby 的非商業及 AI 訓練條款 | 改用 Pro 或其他 host，或確認可接受及 opt-out；付費素材不可先上載 | 首次部署前 |
| OD-08 | 獨立備份方案（`21` §3） | 不買硬件：P1 只用可重取素材＋加密異地副本，T00 完成還原測試；或另一實體 SSD（CR-009，待批准）；P4 前必須有加密異地 | **P1 前** |
| OD-09 | Git LFS | 暫不啟用 | P1 結束 |
| OD-10 | 安裝 Godot、templates、Blender、Xcode | P1 批准時一併列明；先查內置碟空間 | **P1 前** |
| OD-11 | Apple 帳戶 | P1 用 Owner 的免費 Apple ID 簽署，7 日到期重裝；需要 TestFlight 時才付 US$99 | **P1 前**（免費帳戶）；P5 前（付費） |
| OD-12 | Safari 未達 60 FPS 時 | 選擇：接受穩定 30、桌面 Web＋TestFlight，或縮減 Web | G1；未決定前結果為 PENDING |
| OD-13 | Perfect 投籃是否必入 | 不必入；結果須由物理決定，目標見 OD-19 | P2 前 |
| OD-14 | 正式名稱及商標檢索 | P4 前提出三個候選 | P7 前 |
| OD-15 | Owner 每週時間及測試者 | 以 P1 46／92／232 h 判斷是否接受；G2 起 5–8 人 | **P1 前** |
| OD-16 | AI 生成素材政策 | 只作概念，不直接發行，直至政策獲批 | **P1 前** |
| OD-17 | 接受、退回或修改 CR-001 至 CR-020 | 覆審完成後逐項決定 | **P1 前** |
| OD-18 | Private repo 審批流程（ADR-010 A1） | Owner 親手發布；GitHub 不存 token | 首次部署前 |
| OD-19 | 45 格投籃目標矩陣 | 採用 `07` §5 草案，或修改後凍結 | P1-T11 前 |
| OD-20 | iOS 觸控時間戳 plugin | 先分段量度；只有軟件段超標才有用 | P1-T14 結果後 |
| OD-21 | 自動化後餘下的動作清理由誰做 | 等 CP-1 六個 clip 的實測；選 Owner、兼職動畫師（先報價），或減 clip／買動作包 | CP-1 結果後，其餘 16 個 clip 前 |

P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17。

## 28. Independent Review Checklist
[Phase 0 Review Package](reviews/PHASE-0-REVIEW-PACKAGE.md)。

## 29. Final Technical Recommendation
使用 Godot 4.7.2、typed GDScript、雙 renderer、自訂球 solver、AnimationTree＋IK、Utility AI。開始時只證明一名角色與一個球。若 G1 失敗，不以更多系統掩蓋問題。

---

# Summary Tables

## A. 已確認需求（OWNER CONFIRMED）
3D anime 風格 3v3；單場本身好玩；離線優先；iPhone 為主要原生平台；macOS、Windows、iPad 次要；iPhone Safari／桌面 Web 試玩；原創內容；Godot 首選；SDD；外置 SSD；private GitHub；Vercel 關聯但不部署；P1 必須另行批准。

## B. 建議但未批准
全部 ADR-001 至 011 及其 R1 修訂建議、CR-001 至 020、規則變體、frame data、σ 公式、五級 AI、六名角色、所有預算、97 項 AC、Phase 工期及三項特色。

## C. 未解決技術問題

| ID | 問題 | 解決位置 |
|---|---|---|
| TQ-01 | GDScript solver 及 AI 在基線 iPhone 的實際 ms | P1-T15、P2 |
| TQ-02 | 免費 mocap 清理後可否混成一致風格 | P1-T02、T10–13 |
| TQ-03 | 10% 身高差下 IK 是否仍自然 | P1-T09 |
| TQ-04 | Safari 聲音及記憶體能否穩定 15 分鐘 | P1-T16 |
| TQ-05 | 一套 toon shader 能否維持兩個 renderer | P1-T03 |
| TQ-06 | iOS／Web 觸控 timestamp 精度及觸控取樣率；接收時刻在 30 FPS 判錯 33.5% 是均勻分佈離線模型，非實測 | P1-T14、OD-20 |
| TQ-07 | Perfect 投籃在真防守下是否過強 | P2-T10 |
| TQ-08 | Vercel 登入保護下 iPhone 使用是否順暢 | 獲批首次 preview |
| TQ-09 | 約 27 ticks 的真實換手在觸控下是否夠快 | P1-T10、T21 |
| TQ-10 | σ 校準表能否令全部 45 格 ≤ 2 個百分點 | P1-T11、P2-T10 |
| TQ-12 | 六個核心 clip 的清理可自動化多少 | P1-T02（CP-1） |
| TQ-11 | Godot 同一 commit 匯出能否逐 byte 相同 | P1-T16 |

## D. 必須由 Prototype 驗證
自訂 solver 優於 Jolt；掌球 P95 ≤ 2 cm；22 clips 足夠證明手感；六角色替身 60 FPS；觸控掃動可靠；Safari 可玩；鏡頭方向舒適；固定控制在 P3 仍有足夠無球深度。

## E. 功能比較

| 功能 | P1 | MVP | Vertical Slice | Full Release |
|---|---|---|---|---|
| 比賽 | 無對手 | 完整 3v3 | 完整 3v3 | 多種模式 |
| 角色 | 1 候選 | 6 正式＋簡版創角 | 6 正式 | 擴充 |
| 球場 | 灰盒 | 1 正式 | 1 正式 | 3 起，願景 7 |
| 動作 | 約 22 clips | 70–95 | 核心動作正式品質 | 160–220 |
| AI | 無 | 五級 | 至少三級可展示 | 加習慣與默契 |
| 模式 | Practice sandbox | Quick、Practice、Tutorial、簡版守場 | Quick | Career、League、完整守場 |
| 養成、存檔 | 無 | 基本 | 無 | 完整 |
| Online | 無 | 無 | 無 | P8，另行決定 |

Vertical Slice（P4）在 MVP（P5）之前：slice 先證明品質，MVP 再補產品完整性。

## F. 免費與付費素材

| 類別 | 免費 | 付費 | 判斷 |
|---|---|---|---|
| 一般移動 | 足夠 | 少量補充 | 免費 |
| 籃球動作 | 可原型，缺銜接 | US$70–1,200 包仍需清理 | 先免費，再試一包 |
| Anime 角色 | VRoid 可原型 | 委託品質較高 | 最大現金項 |
| 場地 | CC0＋自製可行 | 可節省時間 | 免費優先 |
| 聲音 | 自錄＋CC0 | 混合補充 | 免費優先 |

## G. 各階段 gate

| Gate | 必須證明 |
|---|---|
| G0 | 規劃經獨立審核，Owner 決定 |
| G1 | 接觸、終結、iPhone 及 Web 結論 |
| G2 | 1v1 無獎勵仍好玩 |
| G3 | 3v3 AI 及無球玩法 |
| G4 | 正式品質及 30／60 分鐘真機 |
| G5 | 新玩家可獨立完成，存檔可靠 |
| G6 | 內容可擴充而不重複崩壞 |
| G7 | Beta、合規、發行批准 |
| G8 | 連線延遲及營運可行 |

## H. Top 10 Risks
見 [14](14-RISK-REGISTER.md) RISK-01 至 RISK-10。

## I. 必須由 Owner 決定
以第 27 章為唯一來源。

P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17。

OD-07、OD-18 阻擋任何部署；OD-19 阻擋 P1-T11；OD-05 決定最終美術可達程度。

## J. 第一個可玩版本
一名角色在灰盒半場，用 iPhone 觸控自由移動、左右手運球、跳投、上籃和單手入樽；每球使用真 solver；有落地及框聲；可顯示失誤原因、慢鏡和 build SHA。沒有對手，也不聲稱是比賽。

## K. Reviewer 特別審查
1. 自訂球 solver 的範圍及 torus 計算。
2. σ 模型是否令空位外線過強。
3. 掌球標準能否在 22 clips 內合理驗證。
4. 69 個 P0 是否過多。
5. Owner 工時估算是否仍太樂觀，特別是動作清理及 P4。
6. AN-03、Unity EULA、Mixamo、Vercel 條款解讀。
7. 單人控制與 AI 風險。
8. Web 強制目標會否拖慢主產品。

---

# Final Critical Review

| # | 問題 | 誠實答案 |
|---:|---|---|
| 1 | 是否有趣？ | **未知。** 對抗設計有合理基礎，但只有 G2、G3 能回答。 |
| 2 | 原創性？ | 籃球核心屬常見類型；默契、守場、Tape 的組合有辨識度，但要玩家感受得到才算。 |
| 3 | 技術選型合理？ | 合理。Web＋AI agent＋16 GB 使 Godot 較合適；動畫生態是主要代價。 |
| 4 | 一名 Owner 加 agent？ | 原型至灰盒 3v3 可行；正式六角色及動畫在沒有外部美術下高風險。 |
| 5 | 素材可取得？ | 原型素材大致可以；一致的正式素材未證明。 |
| 6 | 球與手可同步？ | 技術方法可行，自然程度須由 P1 證明。 |
| 7 | AI 有團隊籃球能力？ | 三人半場令問題可控；標註情境及 replay 前不能聲稱成功。 |
| 8 | iPhone 60 FPS？ | 有合理機會，但沒有實測。 |
| 9 | 過度工程？ | 文件量偏大；執行架構已刻意收細。P2 前不應建立 Career、連線或商店抽象。 |
| 10 | 最可能重做？ | 運球動畫、投籃平衡、AI 權重、觸控手勢、角色 shader。 |
| 11 | 互相衝突？ | Premium 角色對低預算；Safari 對高畫質；真實物理對易玩；零成本對授權清晰；短時間對人手審美。已用分平台、hybrid 及 gate 處理，不能完全消除。 |
| 12 | 最低成本驗證？ | 六角色效能替身、一段掌球慢鏡、50 球真機投籃，放在 P1 首段。 |
| 13 | 首個 prototype 證明甚麼？ | 真 iPhone 上，手、球、腳、框及操作可以同時可信。 |
| 14 | 應延後？ | Career、online、天氣、晝夜、全 zone、No-look、七球場、PWA。 |
| 15 | 未解決前不可擴張？ | G1 前不加角色；G2 前不做 3v3 內容；G3 前不買整套美術；獨立備份前不接收唯一素材。 |

## 結論
- **Overall Feasibility：** 核心 prototype 中高；灰盒 3v3 中；達到 Premium 正式品質而維持低預算，低至中。
- **Technical Direction：** 第 29 章。
- **Product Scope：** 1v1 → 灰盒 3v3 → 一場地六角色 → 離線 MVP。
- **First Prototype：** 表 J。
- **Critical risks：** 動作、掌球、樂趣、角色品質、隊友 AI。
- **Required decisions：** 第 27 章 P1 阻擋集合；部署前另加 OD-07、OD-18。
- **Recommendation：CONDITIONAL GO（只限 Phase 1）。** 條件為上述決定已完成、AN-03 等條款核實、G1 按原標準執行。這是專業建議，不是授權。

PHASE 0 — R2 SUBMITTED FOR REVIEW
OWNER APPROVAL — PENDING
INDEPENDENT ACCEPTANCE — PENDING
PHASE 1 — NOT AUTHORIZED
IMPLEMENTATION — NOT AUTHORIZED
DEPLOYMENT — NOT AUTHORIZED
