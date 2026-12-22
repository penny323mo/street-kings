# 13 — Master Implementation Plan

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

狀態：PROPOSED｜版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22。沒有任何 Phase 1 工作獲授權。

## 1. 次序與 Critical Path

```mermaid
flowchart LR
  A[Owner 批准 P1<br/>iPhone 型號] --> B[工具鏈與測試骨架]
  B --> C[球 solver 與球權]
  B --> D[角色匯入與接觸 metadata]
  C --> E[運球同步]
  D --> E
  E --> F[跳投 → 上籃 → 入樽]
  F --> G{G1 技術 gate}
  B --> H[iPhone 與 Web 替身場景] --> G
  G --> I[1v1 攻防] --> J{G2 好玩 gate}
  J --> K[傳球、空間、團隊 AI] --> L{G3 三場無獎勵測試}
  L --> M[美術 vertical slice] --> N{G4 正式品質}
  N --> O[MVP] --> P[內容] --> Q[發行]
```

**Critical path：** 角色 rig／接觸 metadata → 掌球同步 → 終結動作 → 1v1 手感 → 團隊 AI → 正式角色美術 → 發行。球物理、規則、存檔可並行，不是主要瓶頸。

與 Owner 初稿的調整：
1. 效能與 Web 由後期提前至 P1，以替身場景測試；兩者是二元風險。
2. 2v2 只是 P3 內部測試配置，不作獨立產品模式。
3. P5 加入簡版 Hold the Court，因為它是低成本的特色。
4. 優化不留到 P7；每 Phase 都有 performance gate，P7 只作收尾。

## 2. Definition of Ready／Done

**Ready：** REQ 已 APPROVED；spec 有行為、邊界、AC、TC；依賴已完成；素材授權可用；裝置可用；估算與回退方式已寫。

**Done：** 實作與 spec 一致；新舊測試通過；無新 S0／S1；效能在預算內；視覺工作有影片；真機項有真機證據；文件、traceability、known issues 已更新；commit 已推送；獨立審核完成。**作者只能標 `IMPLEMENTED` 或 `VERIFIED`，不可標 `ACCEPTED`。**

## 3. Change Control
1. 開 `CR-<NNN>`：原因、受影響 REQ／TC、替代方案、成本、舊證據處置。
2. 小改（文字、無行為影響）：作者＋reviewer。
3. 改 AC、範圍、技術或品質：Owner 批准，寫 ADR 或 decision。
4. 更新版本：需求 `0.x` 為審核中；Owner 首次批准為 `1.0`；AC 改動升 minor；移除 P0 升 major。
5. 不可為配合已完成的程式而回寫需求；如發現需求錯誤，要保留舊文與失敗結果。

## 4. Milestone gate
提交 → 自動證據 → 視覺／玩法 → 真機 → 獨立審核 → Owner：`ACCEPT`、`ACCEPT WITH CONDITIONS`、`REWORK`、`PIVOT` 或 `STOP`。沒有回覆不等於批准。條件必須有 task ID 及期限 gate。

## 5. 獨立審核
- 責任：每 Phase 最後一個 task（P1 為 T22）由 Owner 指派 reviewer；作者只交付 evidence bundle。
- Reviewer 必須是沒有參與該實作的 session；優先使用不同模型。
- 輸入：commit SHA、spec、AC、證據、known issues；不預先提供作者期望的 verdict。
- 最少自行重做 20% AC，並包括全部 S0 相關 AC；檢查反例。
- 輸出：阻擋／重要／建議三級，附 file:line 或重現步驟。
- 意見分歧由 Owner 裁決，兩邊理由均存於 `docs/reviews/`。

## 6. Session 連續性

| 制度 | 規則 |
|---|---|
| 開工 | AGENTS 五步；不依賴聊天記憶 |
| Current baseline | `state/current.md` 的 phase、tag、commit；以遠端 Git 為準 |
| Task | 狀態 `TODO / READY / DOING / BLOCKED / REVIEW / DONE`；一個 session 同時一個 `DOING` |
| 收工 | `17` §3 十步；`next-actions` 首項要讓新 agent 可直接開始 |
| 交接 | 已證明、只假設、失敗方法、未提交內容、重現命令 |
| Known issues | ID、等級、重現、影響、owner、到期 gate |
| Regression | 修 bug 先加重現測試；golden replay 不可未經說明更新 |
| 模型／工具改變 | 記錄舊、新、原因、能力差異、需重驗範圍；未知就寫未知 |
| Context 控制 | 每 task 只列 3–6 個必讀檔；規格切細；大型 log 只存摘要 |

## 7. Phase 計劃

### P0 — Research & Specification
Tasks：P0-T01 儲存核對；P0-T02 Git／資產政策；P0-T03 需求追蹤；P0-T04 Vercel 連結；P0-T05 提交審核；P0-T06 R1 修訂（B1–B4、I1–I5）；P0-T07 R2 修訂（R2-B1–B4、R2-I1–I5）。Exit：獨立覆審及 Owner 接受。

### P1 — Technical Feasibility Prototype

| 項目 | 內容 |
|---|---|
| Objective | 用最低成本回答：一個像樣的角色能否在 iPhone 上自然地運球、射、上籃、入樽 |
| Scope | 一名候選角色、一個灰盒半場、球、框；移動、運球、換手、跳投、上籃、入樽、觸控、鏡頭、聲音、iPhone 及 Web 試驗；腳本接球台架 |
| Out | 對手、AI、比賽規則、選單、正式場地、成長、六名角色 |
| Dependencies | P1 阻擋集合（Master 第 27 章）；Owner iPhone；AN-03 等條款核實 |
| Deliverables | 可玩 prototype、測試、trace、真機片、效能報告、技術 ADR、實際工時資料 |
| Risks | RISK-01、02、03、04、06 |
| Test plan | `11` SIM-SHOT（無防守格）、SIM-RIM、animation scan、device、Web 15 分鐘 |
| Exit gate G1 | §7.1 全部通過；Owner 手感及動畫評分；獨立審核 |
| Effort | §8 |
| Fallback | `06` §8、`03` §9、`19` §8 |

#### P1 tasks
每項均須先有 spec，再寫測試，然後實作。Owner 欄是 Owner 親手操作、審片及決定時間，**不包括** Blender 清理（§8）。T19–T23 為 R1 新增；原編號不重用。

| Task | 內容與輸出 | 直接依賴 | REQ | 完成檢查 | Owner |
|---|---|---|---|---|---:|
| **T00** 工具鏈 | 安裝獲批版本；`toolchain.lock`；storage check；內置碟用量；按 OD-08 選定的備份方案（`21` §3）執行並還原一次 | P1 批准及 P1 阻擋集合 | STOR-001、SAVE-005 | 正反案例；CLI 可啟動；checksum 還原 | 2–4 h |
| **T01** 專案骨架 | `project.godot`、目錄、headless 測試、禁用依賴掃描、BuildInfo | T00 | QA-004、WEB-005 | 五個植入缺陷全被攔截 | 0.5 h |
| **T02** 素材入口 | AssetRecord 驗證；AN-01／02／03 授權核實；**六 clip 自動化試驗 CP-1**（§8.1）：retarget、檢查、清理並分項計時 | T01 | ART-006、ANIM-001 | 兩種身高均通過骨架檢查；CP-1 六個 clip 的五項工時、自動化比例、問題報告及 Owner 審片結果 | 1 h |
| **T03** 候選角色 | 一名改造角色、手指、sockets、LOD0／1、雙 renderer toon | T02、T19 | ANIM-001、ART-003 | 三角形／材質預算；真機截圖 | 3–6 h |
| **T04** Motor、輸入 | 加減速（起步、減速上限分開，對齊 `08` §8 與 0.45 s 急停）、重心、邊界、鍵盤／手掣 | T01 | PHYS-009、INPUT-001 | 固定 intent 測試；停定 ≤ 0.45 s | 1 h |
| **T05** Ball solver | 飛行、地、板、torus、連接座、TOI、spin、計分 | T01 | PHYS-001–003 | 100 萬軌跡分片；全部正例；五個 mutant | 0.5 h |
| **T06** Jolt A/B | 同 20 個案例比較準確、穩定、成本；寫 ADR | T05 | PHYS-001 | 決定有數據；不多過兩輪 | 0.5 h |
| **T07** 球權及 replay | 狀態機、claims、事件優先表、seed、hash；PHYS-005 只做 simulation 部分 | T05 | PHYS-004、QA-001、PHYS-005（a） | 非法轉換；全排列；10,000 tick 重播 | — |
| **T08** 移動動畫 | ActionClipData、BlendSpace、plant、多 FPS | T02、T04 | ANIM-002、004、005 | 30/60/120 事件一致；腳滑掃描 | 1 h |
| **T09** IK | Two-bone 手腳、比例修正、限制 | T03、T08 | ANIM-003、004 | 兩種身高接觸資料 | 1 h |
| **T10** 運球、換手 | 跨 clip 時間線、三種高度、左右、轉向、中斷表 | T07、T09 | PHYS-010、ANIM-003、PHYS-005（b）、INPUT-004（queued intent） | 左右各 200 次換手；`09` §2.1 十個輸入案例；慢鏡片 | 2–3 h |
| **T11** 跳投 | Hold／release、σ 校準、回饋；headless＋Mac | T07、T09；OD-19 | PHYS-005（c）、PHYS-006、ANIM-006、INPUT-003 | c=0 的 15 格 × 20,000；多 FPS 判級 | 0.5 h |
| **T12** 上籃 | 起點選擇、左右手、板面 | T10、T11 | ANIM-007、PHYS-005（c） | 32 合法完成＋8 非法拒絕 | 1 h |
| **T13** 入樽 | 可達性、warp、手框、釋放 | T10、T11 | ANIM-008、PHYS-005（c） | 30 合法計分＋10 非法＋6 受封 | 2 h |
| **T14** iPhone 操作 | Touch、時間戳量度、safe area、鏡頭、lifecycle | T03、T10、T11（T19 經 T03） | INPUT-002、003、UI-002、SAVE-003 | 真機錯誤表；中斷各 20 次 | 3–5 h |
| **T15** 效能與聲音 | 正式六角色替身、三段 replay（含入樽）、接觸聲、延遲 | T12、T13、T14、T23 | PERF-001、003、005、ART-003、AUDIO-001 | 真機三段 replay；`12` §3 pacing | 3–4 h |
| **T16** Web | Compatibility、音訊、digest cache、同網絡臨時 HTTPS | T14、T15 | WEB-001–003、AUDIO-002、PERF-005 | iPhone Safari 15 分鐘 | 2–3 h |
| **T17** Evidence bundle | 收齊 T02–T16、T19–T21、T23 結果，**包括 T06 A/B 結論** | T06、T12、T13、T15、T16、T20、T21 | QA-002 | 每項 AC 有證據或 PENDING | 1 h |
| **T18** Preview pipeline | Workflow、smoke、Owner 手動發布 | T16、**另行部署授權** | WEB-004 | 一次批准只有一次部署 | 1 h |
| **T19** iOS 建置 | Export preset、signing、裝到 Owner iPhone、crash log 讀取、7 日到期重裝程序 | T01；Xcode；OD-11 | PERF-001、INPUT-002（前置） | 空白場景在真機啟動，SHA 正確；私隱檔不入 Git | 1–3 h |
| **T20** 傳球台架 | 胸前傳球；腳本接球者（固定、直線移動、伸手攔截），**無 AI、無第二名正式角色** | T07、T09 | PHYS-004、PHYS-007（預檢） | 50,000 次 headless；一段慢鏡片 | 0.5 h |
| **T21** Owner 真機手感 | 觸控 50 球、換手、上籃、入樽評分 | T11、T12、T13、T14 | INPUT-003、ANIM-003 | Owner 評分表 | 1.5–2 h |
| **T22** 獨立審核 | 由**非作者** session 執行；固定 commit；重做 ≥ 20% AC 及全部 S0 相關 AC；輸出 `docs/reviews/P1-REVIEW.md` | T17 | QA-005 | 審核報告；作者不可代寫 verdict | 0.5–1 h |
| **T23** 早期效能替身 | 六個 T03 角色、引擎 IK、outline、一盞陰影燈；只作早期決策 | T03（T19 經 T03） | PERF-001（預檢） | 真機初步數字；不作 G1 證據 | 1–2 h |

##### 依賴矩陣
列依賴欄；●＝直接依賴，○＝間接依賴。由 [`tasks.py`](evidence/phase0-r2/calc/tasks.py) 產生：24 個 tasks、46 條直接依賴、沒有循環。R2 加入 T21 → T12、T13；移除任何一條，`tasks.py` 會以 exit 1 結束。

| 依賴→ | 00 | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| **T00** | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T01** | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T02** | ○ | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T03** | ○ | ○ | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | ● |  |  |  |  |
| **T04** | ○ | ● |  |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T05** | ○ | ● |  |  |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T06** | ○ | ○ |  |  |  | ● | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T07** | ○ | ○ |  |  |  | ● |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T08** | ○ | ○ | ● |  | ● |  |  |  | — |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| **T09** | ○ | ○ | ○ | ● | ○ |  |  |  | ● | — |  |  |  |  |  |  |  |  |  | ○ |  |  |  |  |
| **T10** | ○ | ○ | ○ | ○ | ○ | ○ |  | ● | ○ | ● | — |  |  |  |  |  |  |  |  | ○ |  |  |  |  |
| **T11** | ○ | ○ | ○ | ○ | ○ | ○ |  | ● | ○ | ● |  | — |  |  |  |  |  |  |  | ○ |  |  |  |  |
| **T12** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ● | ● | — |  |  |  |  |  |  | ○ |  |  |  |  |
| **T13** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ● | ● |  | — |  |  |  |  |  | ○ |  |  |  |  |
| **T14** | ○ | ○ | ○ | ● | ○ | ○ |  | ○ | ○ | ○ | ● | ● |  |  | — |  |  |  |  | ○ |  |  |  |  |
| **T15** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ○ | ● | ● | ● | — |  |  |  | ○ |  |  |  | ● |
| **T16** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● | ● | — |  |  | ○ |  |  |  | ○ |
| **T17** | ○ | ○ | ○ | ○ | ○ | ○ | ● | ○ | ○ | ○ | ○ | ○ | ● | ● | ○ | ● | ● | — |  | ○ | ● | ● |  | ○ |
| **T18** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● |  | — | ○ |  |  |  | ○ |
| **T19** | ○ | ● |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | — |  |  |  |  |
| **T20** | ○ | ○ | ○ | ○ | ○ | ○ |  | ● | ○ | ● |  |  |  |  |  |  |  |  |  | ○ | — |  |  |  |
| **T21** | ○ | ○ | ○ | ○ | ○ | ○ |  | ○ | ○ | ○ | ○ | ● | ● | ● | ● |  |  |  |  | ○ |  | — |  |  |
| **T22** | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ○ | ● |  | ○ | ○ | ○ | — | ○ |
| **T23** | ○ | ○ | ○ | ● |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | ○ |  |  |  | — |

**可並行批次：** ① T00 → ② T01 → ③ T02／T04／T05／T19 → ④ T03／T06／T07／T08 → ⑤ T09／T23 → ⑥ T10／T11／T20 → ⑦ T12／T13／T14 → ⑧ T15／T21 → ⑨ T16 → ⑩ T17（T18 只在另獲授權時）→ ⑪ T22。

- **P1 傳球範圍：** 只證明 release、飛行、接球及球權，不證明隊友決策。PHYS-007 的正式驗收仍在 P3-T03。
- **T18 不屬 G1**，沒有部署授權時不阻擋 T17、T22。
- **沒有真機證據的 task 不可完成**：T03、T14、T15、T16、T19、T21、T23。

**每項的 rollback：** 任務在獨立 feature branch；退回上一個通過測試的 merge。

#### 7.1 G1 驗收
1. T05、T07 數學及不變量全部通過。
2. 掌球、腳滑、換手、上籃、入樽達到 `06` §3。
3. iPhone 替身場景通過 `12` §3 原生 60 FPS pacing gate，須附 T15 真機證據；沒有證據即 PENDING，不可 conditional。若已量度而只差 ≤ 20%，須有已量度的減幅方案才可由 Owner 決定 conditional。
4. Owner 真機手感 ≥ 4/5、動畫 ≥ 3/5。
5. iPhone Safari 有 T16 真機結果。穩定 30 FPS 或其他 fallback 在 OD-12 獲批前只可記為 **PENDING**，不算通過。
6. 每個核心 clip 的實際清理工時已有記錄，並用它重估 P3 及 P4。
7. T22 獨立審核完成，所有阻擋項有處置。
8. 判級在 30／60／120 FPS 一致；真機時間戳誤差已量度。

簡單幾何體、空工程或只有 Mac Editor 影片**不可**通過 G1。

### P2 — Core Gameplay Prototype（1v1）

| 項目 | 內容 |
|---|---|
| Objective | 沒有獎勵、只有灰盒場地時，1v1 已令人想再玩 |
| Scope／WBS | T01 pad／鍵鼠；T02 花式、取消、體力；T03 身體接觸；T04 抄截；T05 干擾／阻攻；T06 籃板；T07 規則；T08 1v1 AI＋debug；T09 接觸動畫；T10 射球再校準；T11 exploit 模擬；T12 真人測試；T13 snapshot round-trip |
| Out | 傳球、團隊 AI、成長、正式美術 |
| Dependencies | G1 |
| Deliverables | 1v1 build、frame-data 表、平衡及 playtest 報告 |
| Risks | 無敵招式、碰撞黏人、perfect 射球過強 |
| Tests／evidence | CORE-003、004、007–009，PHYS-008–009，AI-001、002、004、011 |
| Exit G2 | S0／S1 為零；沒有未處理的無敵序列；60% 無獎勵重玩；iPhone 仍達標 |
| Fallback | 減少招式至 crossover、hesitation、step-back；簡化碰撞 |

### P3 — Team Gameplay

| 項目 | 內容 |
|---|---|
| Objective | 證明隊友 AI 與三人戰術 |
| Scope／WBS | T01 2v2→3v3 流程；T02 固定控制；T03 傳球；T04 空間；T05 擋拆；T06 無球；T07 團隊防守；T08 籃板轉換；T09 MVP clips；T10 難度／個性；T11 陣容平衡；T12 soak；T13 HUD；T14 G3 測試 |
| Out | 正式美術、Career、成長、online |
| Dependencies | G2；動作包決定 |
| Deliverables | 完整灰盒 3v3、三場景 replay、AI 報告 |
| Risks | 隊友令人沮喪、動作覆蓋不足、CPU 超支 |
| Tests／evidence | CORE-002、005、006，PHYS-007，AI-003–010 |
| Exit G3 | 1,000 場無死鎖；三個場景可重現；完成三場後 60% 自願再玩；每場蠢行為 ≤ 2 |
| Fallback | A+ 控制；少量指定 play；若仍失敗，產品改為 1v1／2v2 |

### P4 — Production Vertical Slice

| 項目 | 內容 |
|---|---|
| Objective | 一場比賽代表最終品質 |
| Scope／WBS | Art target；六角色；澳門舊區場；shader、LOD；正式動畫清理；HUD；SFX／音樂；VFX；裝置、30／60 分鐘測試 |
| Out | 第二球場、Career、商店 |
| Dependencies | G3、OD-05 預算、獨立備份 |
| Deliverables | 可玩 slice、Art Bible 1.0、資產稽核、效能報告 |
| Risks | 角色美術、成本、熱降頻 |
| Tests／evidence | ART、AUDIO-003、PERF-001、002、004，CORE-010 |
| Exit G4 | Owner 視覺 ≥ 4/5；iPhone 正式素材達標；授權 100%；獨立審核 |
| Fallback | 四名角色；委託臉及髮；降低環境，不降低操作標準 |

### P5 — MVP

| 項目 | 內容 |
|---|---|
| Objective | 可由陌生人獨立完成的離線產品 |
| Scope／WBS | Quick、Practice、Tutorial、選角、簡版創角及成長、簡版守場、默契及 Tape、save、settings、輔助操作 |
| Out | Career、League、online |
| Dependencies | G4；OD-06、11 |
| Deliverables | MVP 候選版、存檔 fixtures、TestFlight 準備 |
| Risks | 介面範圍膨脹、存檔遺失 |
| Tests／evidence | SAVE、UI-003、004、006，CORE-011、012、014 |
| Exit G5 | 8 人 onboarding；存檔 fuzz；所有流程無死路；S0／S1 零 |
| Fallback | 延後默契、Tape、創角外觀；不可延後存檔、tutorial |

### P6 — Content Expansion

| 項目 | 內容 |
|---|---|
| Objective | 證明內容能以資料方式擴充 |
| Scope／WBS | 完整守場；Career 一區試做，成功後擴四區；League／Tournament；第二、三球場；新角色；trait |
| Out | Online |
| Dependencies | G5、MVP 使用者反饋 |
| Deliverables | 每批獨立可發行的 content pack |
| Risks | 內容成本、重複 |
| Tests／evidence | CORE-012、013，AI-012、013，ART-007 |
| Exit G6 | Career 完整路徑；八小時內容實測；沒有新 S0／S1 |
| Fallback | 一區 Career＋守場即可發行 |

### P7 — Optimization & Release

| 項目 | 內容 |
|---|---|
| Objective | 合規、穩定、可支援的發行版 |
| Scope／WBS | 裝置矩陣、localization、accessibility、TestFlight、私隱標示、年齡分級、商店素材、支援及回滾 |
| Out | 新功能 |
| Dependencies | G5（可略過 P6）；Apple membership；名稱檢索 |
| Deliverables | Release candidate、授權及隱私稽核 |
| Risks | 審核拒絕、商標、裝置問題 |
| Tests／evidence | 完整 regression、UI-004、005、PERF |
| Exit G7 | Beta 兩週無 S0；Owner 簽署發行 |
| Fallback | 限地區 soft launch 或延後平台 |

### P8 — Online

| 項目 | 內容 |
|---|---|
| Objective | 先證明 1v1 連線，不預設 3v3 必然可行 |
| Scope／WBS | 延遲原型、server authority、private room、2v2／3v3、matchmaking、ranking |
| Out | 未證明前不承諾 Ranked |
| Dependencies | 有活躍玩家、營運預算、新 threat model |
| Deliverables | 網絡實驗報告，再決定產品 spec |
| Risks | 延遲、作弊、玩家池不足、長期營運 |
| Tests／evidence | NET-002、003；另建 baseline |
| Exit G8 | 80 ms RTT、1% loss 下手感通過 |
| Fallback | 非同步 ghost／共享挑戰 |

## 8. 估算（ESTIMATE）
全部沒有歷史數據。算式見 [`effort.py`](evidence/phase0-r2/calc/effort.py)。

### P1 分項

| 項目 | 樂觀 | 正常 | 保守 | 說明 |
|---|---:|---:|---:|---|
| AI agent 主動產出 | 1.4 h | — | 4.8 h | 24 tasks × 3–10 萬 tokens × 7.25 秒／1,000 tokens；tokens 是粗略假設 |
| 自動執行（測試、匯入、匯出、模擬） | 5 h | 12 h | 20 h | 可與 Owner 工作並行；無實測 |
| Owner 操作、審片、真機驗收 | 30 h | 38 h | 44 h | task 表合計 30.5–44.5 h |
| Blender 清理總量（22 clips × 1.5／3／5 h） | 33 h | 66 h | 110 h | 不論由誰做 |
| 其中由 Owner 承擔 | 10 h（30%） | 33 h（50%） | 110 h（100%） | agent 可寫腳本及做數值檢查，但自然度要人看 |
| 重做 | 6 h（15%） | 21 h（30%） | 77 h（50%） | 以上 Owner 工時的比例 |
| **Owner 合計** | **46 h** | **92 h** | **232 h** | 8 h／週即約 6／11.5／29 週 |

- v0.1 的 P1 為 28／40／70 h，沒有計入大部分清理時間，明顯偏低。
- **素材重用：** 鏡像、共用下身可能減少清理，但沒有證據，不作扣減。
- 30／50／100% 的 Owner 分擔比例**未經實測**，由 CP-1 取代。

#### 8.1 CP-1：六 clip 自動化試驗（T02 出口，PROPOSED）
在做其餘 16 個 clip 前，先用最難的六個核心 clip 量出「自動化可以做多少」：**持球走、換手、crossover、跳投、上籃、單手入樽**。工具定義見 `06` §7.1。來源不足時以自錄補上並註明；不可換成較易的 clip。

| 每 clip（ESTIMATE，小時） | 樂觀 | 正常 | 保守 | 誰做 |
|---|---:|---:|---:|---|
| 自動執行及讀報告 | 0.2 | 0.3 | 0.5 | Agent |
| 人手 Blender 清理 | 0.9 | 1.8 | 3.0 | **待定，OD-21** |
| Owner 審片 | 0.2 | 0.4 | 0.6 | Owner |
| 返工 | 0.2 | 0.5 | 0.9 | 跟隨清理者 |
| 合計（即原 1.5／3／5 h） | 1.5 | 3.0 | 5.0 | |
| 六個合計 | 9 | 18 | 30 | |

22 個 clip 的 Owner 時間敏感度（[`pilot.py`](evidence/phase0-r2/calc/pilot.py)）：

| 清理與返工中可自動化的比例 | 其餘由 Owner 做 | 其餘由他人做，Owner 只審片 |
|---|---:|---:|
| 0% | 28.6／59.4／99.0 h | 4.4／8.8／13.2 h |
| 30% | 21.3／44.2／73.3 h | 4.4／8.8／13.2 h |
| 60% | 14.1／29.0／47.5 h | 4.4／8.8／13.2 h |

比例是敏感度輸入，**不是預測**；沒有證據顯示 60% 可以做到。撰寫腳本本身約 19–58 分鐘 agent 輸出時間（8 個工具 × 2–6 萬 tokens × 7.25 秒／1,000 tokens），不含在真 clip 上除錯，後者未知。

**建議分工（未批准）：** Owner 只負責手感、審美及真機驗收；agent 負責腳本、批次處理、量度及預覽；自動化後餘下的人手清理，按 CP-1 結果在 OD-21 選擇：(a) Owner 自己做；(b) 找兼職動畫師，先取報價；(c) 減少 clip 或改用付費動作包。不預設清理必須由 Owner 做，亦不預設可以全自動。

**CP-1 出口：**
1. 六個 clip 的五項時間（匯入、清理、標記、審片、返工）分人、機記錄。
2. 每個 clip 有逐格問題報告、多角度預覽、修改前後數值，並保留原檔。
3. Owner 逐個評 1–5；數值合格但 Owner < 3 仍算不合格。
4. **重估：** 其餘 16 個 clip 按難度分類，各取實測中位數 ×（1＋實測返工率），並列最低至最高；更新本表、P3 及 P4 後才可繼續。
5. **停止：** 平均每 clip 總時數（五項合計，與 R1 門檻相同）> 5 h，或兩輪後仍有三個以上 clip 不合格 → 觸發 RISK-01 決定，不做其餘 16 個。


### Owner 工時與日曆

| Phase | Owner 小時：樂觀／正常／保守 | 狀態 |
|---|---:|---|
| P1 | 46／92／232 | R1 重算 |
| P2 | 30／55／95 | v0.1，未重估 |
| P3 | 50／80／145 | v0.1，**未充分計入** MVP 其餘 48–73 個 clips 的清理 |
| P4 | 80／145／255 | v0.1，未重估 |
| P5 | 30／55／95 | v0.1，未重估 |
| P6 | 95／190／380 | v0.1，未重估 |
| P7 | 50／80／130 | v0.1，未重估 |

- 只換 P1 數字，到 MVP 約 236／427／822 h，即 8 h／週約 **30／53／103 週**。
- 若其餘 clips 的清理完全未包含在 P3／P4，再加約 22／90／365 h，變成約 **32／65／148 週**。兩者可能重疊，因此後者是偏高情境。
- v0.1 的 27／47／83 週不應再引用。六個 clip 實測前，不應以任何日期作承諾。
- P8 不估；沒有網絡原型前任何數字都沒有依據。Owner 每週時間減半，日曆便接近倍增。

## 9. 全域 Stop／Pivot
| 時點 | 條件 | 行動 |
|---|---|---|
| G1 | 接觸或動畫兩輪失敗 | 停止擴張；按 `06` §8 選 pivot |
| G1 | iPhone 差 > 20% 且原因在引擎 | 引擎 ADR，Owner 決定 |
| G2 | 兩輪測試後重玩 < 60% | 不加內容；重設核心或停止 |
| G3 | 隊友中位數 < 3/5 | A+／2v2／1v1 pivot |
| G4 | 沒有可負擔方法做六角色 | 四角色、改美術風格或增資 |
| 任何時候 | 未授權素材、唯一副本遺失 | 停止發行，先補救 |
| 任何兩個連續 Phase | 實際 Owner 工時 > 保守值 50% | 強制縮範圍或停止檢討 |
