# Phase 0 R1 — Reviewer Finding Resolution Matrix

Reviewed commit：`0e17d9df4be0117e83a07b0aa03c88f95001e8b9`｜Reviewer verdict：**REWORK**｜修訂日期 2026-12-22
作者只可標 `ADDRESSED`，不可標 `CLOSED`；是否關閉由獨立 Reviewer 決定。行號指 reviewed commit。

## 總表

| ID | 作者立場 | 狀態 | 主要 CR |
|---|---|---|---|
| B1 | 接受；另發現兩個相關錯誤 | ADDRESSED | 001、002、004、007 |
| B2 | 接受；對「16 ticks 不可能」作物理補充 | ADDRESSED | 003、004 |
| B3 | 接受；另量化時間戳問題 | ADDRESSED，Safari fallback PENDING | 005、006 |
| B4 | 接受 | ADDRESSED | 007、008、009 |
| I1 | 接受；另發現三個座標／速度錯誤 | ADDRESSED | 010 |
| I2 | 接受；原設計在 Free、Pro、Team 均不可行 | ADDRESSED，待 OD-18 | 011 |
| I3 | 接受 | ADDRESSED | 012 |
| I4 | 接受 | ADDRESSED | 013 |
| I5 | AN-03 接受；Mixamo 官方頁未能直接讀取 | **PARTIAL** | 014 |

## B1 — Ball physics and scoring

| 欄位 | 內容 |
|---|---|
| 原文位置 | `07` L33 常數、L45 torus、L94–98 狀態及計分、L143 σ 表、L162 入樽；`01` L23；`04` L181；`11` L26、L29；`02` L318 |
| 原因 | 把「框內半徑」直接當作 torus 中心線；AC 只限制上限次數 |
| 影響 | 實際內半徑只有 0.216 m；入樽 0.12 m 超出 0.1095 m 上限 1.05 cm；永不計分的程式可通過；離散檢查可穿框 |
| 修訂 | `07` §2–5：0.234 m、TOI、狀態、`shot_id`、入樽七步、事件表、權責、正例；`04` §3、§9–10；`01` §1；`11` §2；REQ PHYS-001–004、006、008，ANIM-007、008 |
| 驗證 | `cases.py` 全部通過：兩分、三分、上籃、擦板、2,000 次入樽剛好計分；由底穿上不計；12.6／25／40 m/s 無穿透；4,000 條隨機軌跡最大漂移 8.5e-06 m |
| 投籃分佈 | 差異 +5.04 個百分點，Reviewer 為 +5.125；結論一致。絕對值 72.1 對 68.6，可能來自出手角、截斷及碰撞處理；Reviewer 的 seed 與假設未知，**不能聲稱已完全解釋** |
| 額外發現 | (1) v0.1 armed 規則會令「由底穿上再落下」重新 armed 而計分，已修正。(2) 45 格中 v0.1 σ 公式**全部過易**，最多高 46 個百分點 |
| 殘餘風險 | 連接座、旋轉、摩擦、手框接觸未模擬；100 萬軌跡及 GDScript 成本要到 T05；goaltending 的 FIBA 原文未核實；純乘積 σ 只有 35／45 格達標 |

## B2 — Animation and dribble synchronization

| 欄位 | 內容 |
|---|---|
| 原文位置 | `01` L68；`07` L94、L177 起；`06` L62；`04` L91；`02` L524、L558 |
| 原因 | 把身體 frame data 當成球的飛行時間；兩份規格各自訂骨盆標準；COR 沒有共用常數 |
| 影響 | 球會在手到達前瞬移，或 clip 被過度加速；25 cm 標準會放過明顯跳動 |
| 驗算 | 23.11／28.53／33.15 ticks 完全重現（COR 0.76）；改 0.78 為 23.43／28.93／33.61 |
| 補充／部分異議 | 16 ticks **並非物理上不可能**：0.55 m 高以 3.5 m/s 下壓、2.0 m/s 接球可達到。但會變成大力拍球，0.95 m 更要 6.8 m/s，因此仍接受 finding 並改時間線 |
| 修訂 | `07` §6：四種時間、跨 clip 表、左右手、五類中斷、四項量度；`06` §3 骨盆殘差、禁止平滑；`04` §3；REQ PHYS-005、010，ANIM-003、005、007、008 |
| 驗證 | `dribble.py`；上籃 32＋8、入樽 30＋10＋6，全部拒絕會失敗 |
| 殘餘風險 | 最快換手約 27 ticks，手感可能偏慢（RISK-28）；自然度只能由 T10、T21 真機判斷 |

## B3 — Performance and device gates

| 欄位 | 內容 |
|---|---|
| 原文位置 | `12` L27、L28；`09` L59；`13` §7.1 |
| 原因 | 用固定毫秒門檻，沒有按目標 FPS 及刷新率計算 |
| 影響 | 完美 30 FPS 必定失敗；60 Hz 正常量度誤差亦可能超過 16.7 ms；投籃判級受 FPS 影響 |
| 修訂 | `12` §3：週期化 late frame、hitch ms/s、三種時間、背景規則、量度精度；`09` §4 時間戳；`11`、`13` G1；ADR-002 建議 |
| 驗證 | `pacing.py` 11 組序列符合預期；`timing.py`：以接收時刻判級，30 FPS 判錯 33.5%，60 FPS 16.7%，120 FPS 8.3%；±1 ms 時間戳為 1.1% |
| 不變 | 原生 60 FPS、每分鐘 ≤ 1 次 late frame、±25 ms 均未放寬。Safari 穩定 30 為 PENDING（OD-12） |
| 殘餘風險 | 沒有真機；引擎能否提供上屏時刻及觸控時間戳未驗證；判錯率假設誤差在 ±100 ms 均勻分佈 |

## B4 — Implementation plan and traceability

| Reviewer 重點 | 處理 |
|---|---|
| T03 前缺 iOS build | 新增 T19；T03 依賴 T19 |
| T07 的 PHYS-005 | T07 只做 simulation 部分；T10–T13 分段完成 |
| T11 Owner 50 球早於 T14 | 移至新 T21，依賴 T11、T14 |
| T15 入樽 replay | T15 依賴 T12、T13、T14、T23 |
| T16 AUDIO-002 | T16 依賴 T15 |
| T17 納入 T06 | T17 直接依賴 T06 |
| P1 傳球及 50,000 次 | 新增 T20：腳本接球者，無 AI；正式 PHYS-007 仍在 P3 |
| T18 授權 | 獨立授權，不在 G1 上游 |
| QA-005 | 新增 T22，由非作者 session 交付 |
| Owner decisions | Master v0.2 第 27 章為唯一來源；其他位置只引用同一「P1 阻擋集合」，由 `check_docs.py` 核對 |
| SAVE-005 | A 另一實體磁碟在 T00；B 加密異地在 P4 前；另有 interlock |
| 45 格 | `07` §5：15 格 P1、30 格 P2；`targets.py` 在任何模型輸出前寫成 |

| 欄位 | 內容 |
|---|---|
| 原文位置 | `13` L96、L100、L110；Master v0.1 L153、L248；`21` L27；`11` L26 |
| 原因 | 依賴只按開發直覺填寫，沒有反向檢查每項完成條件；決定表重複維護 |
| 影響 | 工作會在缺少真機、動畫或觸控時被要求完成；Owner 不知哪些決定真正阻擋 |
| 驗證 | `tasks.py`：無循環，指定上游關係全部通過；`check_docs.py` 核對 task、依賴與文件 |
| 殘餘風險 | 目標矩陣仍是設計判斷，未經玩家測試；task 大小未有實際數據 |

## I1 — AI scenarios

| 欄位 | 內容 |
|---|---|
| 原文位置 | `08` L48、L94、L119、L139 及場景三 |
| 原因 | 座標、距離與時間各自填寫，沒有互相計算 |
| 驗算 | U–A 7.666 m 對 6.7 m，finding 成立 |
| 額外發現 | A 要以 11.1 m/s 跑到底角；(−6.3, 0.3) 在底角線內只值兩分；L4 ±20% 亦低於 200 ms（192） |
| 影響 | 推演不能作測試 fixture；AI 可能提早知道反彈結果 |
| 修訂 | `08` §2、§3、§6、§8：三場景重算；高球 0.60 → 0.90 秒；觸框前只用先驗；範圍式反應；`P(OREB｜miss)` |
| 驗證 | `ai_scenarios.py` 全部通過 |
| 殘餘風險 | 防守站位及 P(complete) 仍是假設；場景二選擇接近均勢；不代表 AI 已能執行 |

## I2 — Private GitHub and deployment

| 欄位 | 內容 |
|---|---|
| 原文位置 | `20` L14、L74；`17` §1；ADR-010 |
| 原因 | 假設 environment 審批適用於 private repo |
| 影響 | 原審批 gate 根本不能設置 |
| 核實 | 官方文件：required reviewers 在 Free、Pro、Team 只限 public；Free private 沒有 environment secrets 及 branch protection。本 repo API 亦回應 403 |
| 修訂 | `20` §1–3、§8–10；`17`；ADR-010 A1；repo 永久 private |
| 驗證 | API 讀回；沒有修改 GitHub 或 Vercel 設定 |
| 殘餘風險 | Agent 與 Owner 共用帳戶，現有 CLI 已登入，仍屬流程約束；自簽憑證在 iOS 的行為未測 |

## I3 — Build reproducibility

| 欄位 | 內容 |
|---|---|
| 原文位置 | `19` L48 起；`20` §3、§5 |
| 原因 | 以 SHA 代表產物，但 BuildInfo 內含可變時間 |
| 影響 | 同 SHA 重建可在 immutable cache 內混版 |
| 修訂 | `19` §5：`artifact_digest`、`build_uid`、source time、發布次序、回滾；REQ WEB-003、005；ADR-008 建議 |
| 驗證 | `build_identity.py` 八項通過 |
| 殘餘風險 | Godot 匯出是否逐 byte 相同、CDN 實際 header 未測 |

## I4 — Cost and timeline

| 欄位 | 內容 |
|---|---|
| 原文位置 | `06` L120；`13` L237；`10` L70 |
| 原因 | 知道每 clip 1.5–5 h，但沒有乘 22 加入 P1；方案 C 有一項沒有計價 |
| 影響 | P1 Owner 時間明顯低估；預算上限有誤導性 |
| 修訂 | `13` §8 六類分開：P1 Owner 46／92／232 h；MVP 約 30／53／103 週，偏高情境 32／65／148 週；`10` §6 |
| 核算 | 方案 B 115–305 正確；方案 C 7,000–20,200 算術正確，但不包括動畫師或自訂捕捉，**不是上限** |
| 殘餘風險 | Owner 清理比例 30／50／100% 及重做率均為假設；P2–P7 未重估；首六個 clip 後必須重算 |

## I5 — Asset licensing

| 欄位 | 內容 |
|---|---|
| 原文位置 | `10` L12、L13 |
| AN-03 | 直接讀到原作者頁：23 段 FBX、60 FPS、個人及商業免費、無須署名、不可獨立再分發。頁面**沒有提及** Web distribution 及 AI training；包內條款未讀 |
| Mixamo | 指定官方 URL 兩次回應 HTTP 403，沒有繞過限制。只記錄搜尋摘要及 Adobe 員工論壇帖，等級維持 S，**不聲稱已讀官方頁** |
| 影響 | AN-03 可列為 P1 首選候選；Mixamo 維持不用 |
| 修訂 | `10` §1、§1.1 |
| 驗證 | 沒有下載任何素材 |
| 殘餘風險 | 請 Reviewer 或 Owner 在瀏覽器核對 Mixamo FAQ；AN-03 用於 Web 前須取得作者書面答覆 |
