# 13 — Master Implementation Plan

狀態：PROPOSED｜版本 0.1｜2026-12-22。沒有任何 Phase 1 工作獲授權。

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
Tasks：P0-T01 儲存核對；P0-T02 Git／資產政策；P0-T03 需求追蹤；P0-T04 Vercel 連結；P0-T05 提交審核。Exit：Owner 與 reviewer 接受。

### P1 — Technical Feasibility Prototype

| 項目 | 內容 |
|---|---|
| Objective | 用最低成本回答：一個像樣的角色能否在 iPhone 上自然地運球、射、上籃、入樽 |
| Scope | 一名候選角色、一個灰盒半場、球、框；移動、運球、換手、跳投、上籃、入樽、觸控、鏡頭、聲音、iPhone 及 Web 試驗 |
| Out | 對手、AI、比賽規則、選單、正式場地、成長、六名角色 |
| Dependencies | OD-01、02、08、10；Owner iPhone；AN-03 等條款核實 |
| Deliverables | 可玩 prototype、測試、trace、真機片、效能報告、技術 ADR、實際工時資料 |
| Risks | RISK-01、02、03、04、06 |
| Test plan | `11` SIM-SHOT（無防守格）、SIM-RIM、animation scan、device、Web 15 分鐘 |
| Exit gate G1 | §7.1 全部通過；Owner 手感及動畫評分；獨立審核 |
| Effort | §8 |
| Fallback | `06` §8、`03` §9、`19` §8 |

#### P1 tasks
每項均須先有 spec，再寫測試，然後實作。時間為 agent 主動產出加自動執行；Owner 時間另列。

| Task | 內容與輸出 | 依賴 | REQ | 完成檢查 | Owner |
|---|---|---|---|---|---:|
| **T00** 工具鏈 | 安裝獲批版本；`toolchain.lock`；storage check；內置碟用量；獨立備份與一次還原 | 批准 | STOR-001、SAVE-005 | 正反案例；CLI 可啟動；checksum 還原 | 2–4 h |
| **T01** 專案骨架 | `project.godot`、目錄、headless 測試、禁用依賴掃描、BuildInfo | T00 | QA-004、WEB-005 | 五個植入缺陷全被攔截 | 0.5 h |
| **T02** 素材入口 | AssetRecord 驗證；AN-01／02／03 授權核實；retarget 6 個 clip | T01 | ART-006、ANIM-001 | 兩種身高均通過骨架檢查 | 1 h |
| **T03** 候選角色 | 一名改造角色、手指、sockets、LOD0／1、雙 renderer toon | T02 | ANIM-001、ART-003 | 三角形／材質預算；真機截圖 | 3–6 h |
| **T04** Motor、輸入 | 加減速、重心、邊界、鍵盤／手掣 | T01 | PHYS-009、INPUT-001 | 固定 intent 測試；停定 ≤ 0.45 s | 1 h |
| **T05** Ball solver | 飛行、地、板、torus、spin、計分 | T01 | PHYS-001–003 | 100 萬軌跡分片；5 mm 求解誤差 | 0.5 h |
| **T06** Jolt A/B | 同 20 個案例比較準確、穩定、成本；寫 ADR | T05 | PHYS-001 | 決定有數據；不多過兩輪 | 0.5 h |
| **T07** 球權及 replay | 狀態機、claims、possession_id、seed、hash | T05 | PHYS-004、005、QA-001 | 非法轉換；10,000 tick 重播 | — |
| **T08** 移動動畫 | ActionClipData、BlendSpace、plant、多 FPS | T02、T04 | ANIM-002、004、005 | 30/60/120 事件一致；腳滑掃描 | 1 h |
| **T09** IK | Two-bone 手腳、比例修正、限制 | T08 | ANIM-003、004 | 兩種身高接觸資料 | 1 h |
| **T10** 運球、換手 | 彈道求解、三種高度、左右、轉向 | T07、T09 | PHYS-010、ANIM-003 | 200 次換手；慢鏡片 | 2–3 h |
| **T11** 跳投 | Hold／release、σ 模型、回饋 | T07、T09 | PHYS-006、ANIM-006、INPUT-003 | 無防守 15 格 × 20,000；Owner 50 球 | 2 h |
| **T12** 上籃 | 起點選擇、左右手、板面 | T11 | ANIM-007、PHYS-005 | 40 起點 | 1 h |
| **T13** 入樽 | 可達性、warp、手框、釋放 | T11 | ANIM-008 | 30 合法＋10 非法起點 | 2 h |
| **T14** iPhone 操作 | Touch、safe area、鏡頭、lifecycle | T04、T10 | INPUT-002、UI-002、SAVE-003 | 真機錯誤表；中斷各 20 次 | 3–5 h |
| **T15** 效能與聲音 | 六角色替身、shadow、outline、IK；接觸聲；延遲 | T03、T09、T14 | PERF-001、003、005、ART-003、AUDIO-001 | 真機三段 replay；P95／P99 | 3–4 h |
| **T16** Web | Compatibility、音訊、SHA cache、本機 HTTPS 或獲批 preview | T14 | WEB-001–003、AUDIO-002、PERF-005 | iPhone Safari 15 分鐘 | 2–3 h |
| **T17** Evidence | Trace bundle、報告、獨立重現 | T10–T16 | QA-002 | Reviewer 獨立重播 | 1 h |
| **T18** Preview pipeline | Workflow、smoke、人手 gate | T16、**另行部署授權** | WEB-004 | 一次批准只有一次部署 | 1 h |

**執行次序：** T00→T01；然後 T02、T04、T05 並行；T15 的簡化版在 T03 後立即先跑一次，不等 T14。T18 不獲授權時不阻擋 G1，Web 可由同一網絡的 HTTPS 測試。

**每項的 rollback：** 任務在獨立 feature branch；退回上一個通過測試的 merge。

#### 7.1 G1 驗收
1. T05、T07 數學及不變量全部通過。
2. 掌球、腳滑、換手、上籃、入樽達到 `06` §3。
3. iPhone 替身場景 60 FPS P95 達標；若只差 ≤ 20%，須有已量度的減幅方案才可 conditional。
4. Owner 真機手感 ≥ 4/5、動畫 ≥ 3/5。
5. iPhone Safari 結果明確：通過，或已提出 fallback 供決定。
6. 每個核心 clip 的實際清理工時已有記錄，並用它重估 P3 及 P4。
7. 獨立 reviewer 重做抽樣。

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
### 假設
- 一名 Owner，每星期投入 8 小時，並無全職美術或動畫師。
- Agent 時間不是主要限制。依本 session 的產出速度約 7.25 秒／1,000 output tokens；若一個 P1 task 連 spec、測試、程式與修改需 30k–100k tokens（粗略假設），純產出約 4–12 分鐘。真正時間花在匯入、測試、匯出、除錯來回、等待人看畫面及真機。
- P1 共 19 tasks，因此 agent 純產出約 1–4 小時；包括工具執行與 2–4 輪修正，粗估 8–25 小時 session 時間。這個範圍沒有歷史數據，P1 後必須以實際紀錄取代。
- 不估後期 token 總量，因為沒有可靠依據。

### Owner 工時與日曆

| Phase | Owner 小時：樂觀／正常／保守 | 以 8 h／週換算 |
|---|---:|---:|
| P1 | 28／40／70 | 3.5／5／9 週 |
| P2 | 30／55／95 | 4／7／12 |
| P3 | 50／80／145 | 6／10／18 |
| P4 | 80／145／255 | 10／18／32 |
| P5 | 30／55／95 | 4／7／12 |
| P6 | 95／190／380 | 12／24／48 |
| P7 | 50／80／130 | 6／10／16 |

- 到 MVP（P1–P5）：約 27／47／83 週。
- 不做 P6 而發行：約 33／57／99 週。包括 P6：約 45／81／147 週。
- P8 不估；沒有網絡原型前任何數字都沒有依據。

Owner 小時包括審片、手感、錄動作、Blender 判斷、真機及決策。P4 不確定性最大：若委託角色，Owner 時間可能下降而現金上升；若自行製作，保守值也可能不足。Owner 每週時間減半，日曆便接近倍增。

P1 task 表的 Owner 時間合計約 27.5–37.5 小時；樂觀值取接近下限，正常值略高於上限以包含返工。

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
