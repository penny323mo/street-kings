# 02 — Master Requirements

版本 0.2-R2（PROPOSED）｜2026-12-22｜共 **97** 項：P0 69、P1 20、P2 6、P3 2。

需求基線狀態：**PROPOSED，尚未獲 Owner 批准。** 在批准前，任何門檻都可以在審核中修改；批准後按 `13` §3 Change Control。

R1、R2 改動見 `change-requests/README.md`；v0.1 原文保存在 tag `phase0-submitted-v0.1`。

## 使用方法
- 完整 ID 為 `REQ-<類別>-<編號>`。原指令的 12 類全部保留，另加 `WEB`、`STOR`、`GOV` 以承載 Amendment 001。
- 每項有一個主測試 `TC-<類別>-<編號>`；細分案例加後綴，例如 `TC-PHYS-003-a`。
- Evidence 等級 E1–E5 見 `11` §4。所列數值是驗收門檻，不是現有成績。
- 狀態流程：`PROPOSED → APPROVED → SPECIFIED → IN_PROGRESS → IMPLEMENTED → VERIFIED → ACCEPTED`；另有 `BLOCKED`、`DEFERRED`、`WITHDRAWN`。只有 Owner 可設定 `ACCEPTED`。

| 類別 | 數量 |
|---|---:|
| CORE 核心玩法 | 14 |
| PHYS 物理 | 10 |
| ANIM 動畫 | 10 |
| AI AI | 13 |
| ART 美術與素材 | 7 |
| INPUT 輸入 | 6 |
| UI 介面與鏡頭 | 6 |
| AUDIO 音訊 | 3 |
| PERF 效能 | 5 |
| SAVE 存檔與復原 | 5 |
| NET 連線 | 3 |
| QA 品質與證據 | 5 |
| WEB Web 與版本 | 5 |
| STOR 儲存 | 2 |
| GOV 治理與基礎設施 | 3 |

## CORE — 核心玩法

### REQ-CORE-001 — 核心樂趣獨立於養成

| 欄位 | 內容 |
|---|---|
| Description | 核心樂趣獨立於養成。P2、P3 可玩版本不含升級、獎勵、貨幣或解鎖 |
| Purpose | 落實最高產品原則 |
| Priority／Phase | P0／P2、P3 |
| Dependencies | REQ-CORE-002、REQ-AI-001 |
| Functional spec | P2、P3 可玩版本不含升級、獎勵、貨幣或解鎖；詳見 `00 §2; 11 §6` |
| Non-functional | 完成一場後重開 ≤ 8 s |
| Edge cases | 測試者因新鮮感而重玩 |
| Acceptance criteria | 完成三場後 ≥ 60% 測試者無獎勵下自願再打一場 |
| Test case | TC-CORE-001 |
| Verification | 真人測試 |
| Evidence | E4、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-002 — 完整 3v3 半場比賽

| 欄位 | 內容 |
|---|---|
| Description | 完整 3v3 半場比賽。六名球員、一個籃框，由開場到結果全程可玩 |
| Purpose | 產品主體 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-PHYS-004、REQ-CORE-003 |
| Functional spec | 六名球員、一個籃框，由開場到結果全程可玩；詳見 `01 §1` |
| Non-functional | 1,000 場 soak 無死鎖 |
| Edge cases | 同時計時完結與入球；全員失位 |
| Acceptance criteria | 1,000 場全部到達 FINISHED，無人手介入 |
| Test case | TC-CORE-002 |
| Verification | 模擬＋真人 |
| Evidence | E1、E2、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-003 — 資料化規則引擎

| 欄位 | 內容 |
|---|---|
| Description | 資料化規則引擎。RuleSetData 定義得分、時間、勝分、shot clock、clear、犯規、加時 |
| Purpose | 規則可測及可更改 |
| Priority／Phase | P0／P2 |
| Dependencies | — |
| Functional spec | RuleSetData 定義得分、時間、勝分、shot clock、clear、犯規、加時；詳見 `01 §1` |
| Non-functional | 規則不讀動畫、UI |
| Edge cases | Buzzer 時球在空中；同 tick 犯規與入球 |
| Acceptance criteria | 所有規則表案例通過；轉換 RuleSet 毋須改程式 |
| Test case | TC-CORE-003 |
| Verification | 單元測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-004 — Clear ball

| 欄位 | 內容 |
|---|---|
| Description | Clear ball。守方取得球後須持球者雙腳及球出弧外才可得分 |
| Purpose | 保持半場結構 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-CORE-003、REQ-PHYS-004 |
| Functional spec | 守方取得球後須持球者雙腳及球出弧外才可得分；詳見 `01 §1` |
| Non-functional | 判定 ≤ 1 tick |
| Edge cases | 線上拾球；弧外抄截；未 clear 射入 |
| Acceptance criteria | 18 個幾何案例全部正確，未 clear 入球不計 |
| Test case | TC-CORE-004 |
| Verification | 單元測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-005 — 固定控制一名球員

| 欄位 | 內容 |
|---|---|
| Description | 固定控制一名球員。玩家由始至終控制自己角色，其餘由 AI |
| Purpose | 沉浸及未來連線一致 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-INPUT-001、REQ-AI-003 |
| Functional spec | 玩家由始至終控制自己角色，其餘由 AI；詳見 `01 §2` |
| Non-functional | 控制來源可替換 |
| Edge cases | 玩家閒置；中途接上手掣 |
| Acceptance criteria | 整場控制權無意外轉移；A+ fallback 只可由設定啟用 |
| Test case | TC-CORE-005 |
| Verification | 整合測試＋真人 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-006 — 無球深度

| 欄位 | 內容 |
|---|---|
| Description | 無球深度。要球、空切、設擋、呼叫掩護、box-out 可用 |
| Purpose | 避免無球時沉悶 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-CORE-005、REQ-AI-003 |
| Functional spec | 要球、空切、設擋、呼叫掩護、box-out 可用；詳見 `01 §5` |
| Non-functional | 非觸球玩家每 6 s ≥ 1 次有價值選擇 |
| Edge cases | 隊友拒絕要求；球出手中 |
| Acceptance criteria | 10 場 telemetry 達標；測試者「無球有事做」中位數 ≥ 4/5 |
| Test case | TC-CORE-006 |
| Verification | Telemetry＋真人 |
| Evidence | E2、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-007 — 攻防技巧深度

| 欄位 | 內容 |
|---|---|
| Description | 攻防技巧深度。重心、反應、取消及習慣化決定突破成效 |
| Purpose | 技術大於按鍵速度 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-PHYS-009、REQ-ANIM-005 |
| Functional spec | 重心、反應、取消及習慣化決定突破成效；詳見 `01 §4` |
| Non-functional | 規則對 AI、真人相同 |
| Edge cases | 連續同招；撞上協防 |
| Acceptance criteria | 任一序列 PPP 不高過次佳 20%；三名熟手可解釋兩種反制 |
| Test case | TC-CORE-007 |
| Verification | 模擬＋真人 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-008 — 體力取捨

| 欄位 | 內容 |
|---|---|
| Description | 體力取捨。衝刺、動作、跳躍消耗；死球回復 |
| Purpose | 限制重覆爆發 |
| Priority／Phase | P1／P2 |
| Dependencies | REQ-CORE-007 |
| Functional spec | 衝刺、動作、跳躍消耗；死球回復；詳見 `01 §6` |
| Non-functional | 無隱藏扣減 |
| Edge cases | 體力 0；加時 |
| Acceptance criteria | 低體力效果與公式一致，永不失去控制 |
| Test case | TC-CORE-008 |
| Verification | 單元測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-009 — 角色屬性受壓縮

| 欄位 | 內容 |
|---|---|
| Description | 角色屬性受壓縮。屬性以批准曲線映射，裝備不加數值 |
| Purpose | 防止數值蓋過技術 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-PHYS-006 |
| Functional spec | 屬性以批准曲線映射，裝備不加數值；詳見 `01A §1` |
| Non-functional | 全幅影響不超出規格上限 |
| Edge cases | 極端身高與評分組合 |
| Acceptance criteria | r50 perfect 命中高於 r85 good；陣容勝率 42–58% |
| Test case | TC-CORE-009 |
| Verification | 模擬 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-010 — 六名原創角色

| 欄位 | 內容 |
|---|---|
| Description | 六名原創角色。六人各有體型、打法、弱點、招牌動作、AI 個性 |
| Purpose | 辨識度與玩法差異 |
| Priority／Phase | P1／P4 |
| Dependencies | REQ-ART-002、REQ-AI-010 |
| Functional spec | 六人各有體型、打法、弱點、招牌動作、AI 個性；詳見 `01A §6` |
| Non-functional | 共用骨架 |
| Edge cases | 左右手；身高兩端 |
| Acceptance criteria | 剪影辨認 ≥ 85%；盲看打法辨認 ≥ 60% |
| Test case | TC-CORE-010 |
| Verification | 真人測試 |
| Evidence | E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-011 — Tutorial 及 Practice

| 欄位 | 內容 |
|---|---|
| Description | Tutorial 及 Practice。六課以動作完成；射球練習顯示誤差原因 |
| Purpose | 學習操作 |
| Priority／Phase | P1／P5 |
| Dependencies | REQ-INPUT-001 |
| Functional spec | 六課以動作完成；射球練習顯示誤差原因；詳見 `01 §8` |
| Non-functional | 每課 ≤ 90 s |
| Edge cases | 略過；中途離開 |
| Acceptance criteria | 8 名新玩家中 ≥ 6 名毋須協助完成 |
| Test case | TC-CORE-011 |
| Verification | 真人測試 |
| Evidence | E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-012 — Hold the Court 守場

| 欄位 | 內容 |
|---|---|
| Description | Hold the Court 守場。贏者留場，挑戰者按近期打法選反制 |
| Purpose | 原創重玩特色 |
| Priority／Phase | P1／P5、P6 |
| Dependencies | REQ-CORE-002、REQ-AI-012 |
| Functional spec | 贏者留場，挑戰者按近期打法選反制；詳見 `00 §6` |
| Non-functional | 輸掉不扣養成 |
| Edge cases | 中斷；樣本不足 |
| Acceptance criteria | 連續五場最少出現三種不同反制，賽前顯示原因 |
| Test case | TC-CORE-012 |
| Verification | 模擬＋真人 |
| Evidence | E2、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-013 — Career Mode

| 欄位 | 內容 |
|---|---|
| Description | Career Mode。四區、宿敵、招募、名聲及聯賽 |
| Purpose | 長期目標 |
| Priority／Phase | P2／P6 |
| Dependencies | REQ-CORE-012、REQ-SAVE-001 |
| Functional spec | 四區、宿敵、招募、名聲及聯賽；詳見 `01 §9` |
| Non-functional | 內容資料化 |
| Edge cases | 招滿；敗陣；舊存檔 |
| Acceptance criteria | 完整流程可由新檔完成，無死路 |
| Test case | TC-CORE-013 |
| Verification | 自動路徑＋真人 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-CORE-014 — 自創角色與成長

| 欄位 | 內容 |
|---|---|
| Description | 自創角色與成長。位置、體型、外觀、最多四個 trait；有總預算 |
| Purpose | 個人化 |
| Priority／Phase | P1／P5 |
| Dependencies | REQ-CORE-009、REQ-SAVE-001 |
| Functional spec | 位置、體型、外觀、最多四個 trait；有總預算；詳見 `01A §4–5` |
| Non-functional | 無付費屬性 |
| Edge cases | 舊版 trait 刪除 |
| Acceptance criteria | 任何合法創角通過預算驗證；標準化模式無成長優勢 |
| Test case | TC-CORE-014 |
| Verification | 單元測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

## PHYS — 物理

### REQ-PHYS-001 — 自訂籃球 solver

| 欄位 | 內容 |
|---|---|
| Description | 自訂籃球 solver。重力、地、板、框、身體碰撞及旋轉，60 Hz × 4 substeps |
| Purpose | 可預測、穩定的球 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | 重力、地、板、框、身體碰撞及旋轉，60 Hz × 4 substeps；詳見 `07 §2–3` |
| Non-functional | ≤ 0.4 ms iPhone TARGET；swept TOI 迭代 |
| Edge cases | NaN；框上停留；25 m/s 傳球；球心在框軸 |
| Acceptance criteria | 無誤差出手的框面落點誤差 ≤ 5 mm；不變量全部通過 |
| Test case | TC-PHYS-001 |
| Verification | 單元、模擬 |
| Evidence | E1、E2、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-002 — 框、板碰撞及防穿透

| 欄位 | 內容 |
|---|---|
| Description | 框、板碰撞及防穿透。Torus 中心線 0.234 m（內半徑 0.225）；板面、邊緣、連接座、支柱；signed distance 加 time of impact |
| Purpose | 可信反彈 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-001 |
| Functional spec | Torus 中心線 0.234 m（內半徑 0.225）；板面、邊緣、連接座、支柱；signed distance 加 time of impact；詳見 `07 §3` |
| Non-functional | 100 萬軌跡 |
| Edge cases | 正中心；擦框；同時碰板及框；框底向上；極速 |
| Acceptance criteria | 100 萬軌跡至 25 m/s：穿透 ≤ 0.1 mm、無非法穿越、無 NaN；同時碰板框案例完成兩個接觸 |
| Test case | TC-PHYS-002 |
| Verification | 模擬 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-003 — 幾何計分及 latch

| 欄位 | 內容 |
|---|---|
| Description | 幾何計分及 latch。球心由上而下穿過框面，並經 armed 與 latch；armed 以真正越過時刻的高度判定；計時到時的在空球按 pending shot 處理 |
| Purpose | 杜絕錯計及漏計 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-002 |
| Functional spec | 球心由上而下穿過框面，並經 armed 與 latch；armed 以真正越過時刻的高度判定；計時到時的在空球按 pending shot 處理；詳見 `07 §4; 11 §2` |
| Non-functional | 與命中率計算及計算頻率無關 |
| Edge cases | 由底穿上後出框再入；彈出再入；buzzer 與 shot clock 前後；空心、只擦板；線上出手 |
| Acceptance criteria | 07 §4 正例（兩分、三分、上籃、入樽、擦板、彈入）各計剛好一次且分值正確；全部反例計 0 次；同一輸入在 60／120／240／480 Hz 結果相同；pending shot 案例全部符合；全部 scoring mutant 被攔截 |
| Test case | TC-PHYS-003 |
| Verification | 模擬 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-004 — 單一球權 authority

| 欄位 | 內容 |
|---|---|
| Description | 單一球權 authority。11 個指定狀態、claims、possession_id、shot_id；寫入權責及事件優先表按 07 §4 |
| Purpose | 解決同持及跳位 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-001 |
| Functional spec | 11 個指定狀態、claims、possession_id、shot_id；寫入權責及事件優先表按 07 §4；詳見 `07 §4` |
| Non-functional | 一 tick 只接受一個 claim |
| Edge cases | 同 tick 接球與抄截；遲到事件 |
| Acceptance criteria | 非法轉換全被拒；合法轉換全部可達；50,000 次腳本傳接無雙 owner，固定空位接球成功 ≥ 97% |
| Test case | TC-PHYS-004 |
| Verification | 單元、模擬 |
| Evidence | E1、E2 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-005 — 釋放連續性

| 欄位 | 內容 |
|---|---|
| Description | 釋放連續性。Release 由現時球位開始；量度定義按 07 §6 |
| Purpose | 防止瞬移 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-004、REQ-ANIM-003 |
| Functional spec | Release 由現時球位開始；量度定義按 07 §6；詳見 `07 §4,6` |
| Non-functional | 無隱藏空中修正 |
| Edge cases | 掉幀；動作取消 |
| Acceptance criteria | release_gap P99 ≤ 2 cm，最大 4 cm；關閉 presentation smoothing 量度；運球、投籃、上籃、入樽均有成功 release |
| Test case | TC-PHYS-005 |
| Verification | 模擬＋影片 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-006 — Hybrid 投籃模型

| 欄位 | 內容 |
|---|---|
| Description | Hybrid 投籃模型。能力、時機、距離、干擾、平衡、速度、體力算 σ 及偏差，再求初速 |
| Purpose | 可解釋而有技術 |
| Priority／Phase | P0／P1、P2 |
| Dependencies | REQ-PHYS-001 |
| Functional spec | 能力、時機、距離、干擾、平衡、速度、體力算 σ 及偏差，再求初速；詳見 `07 §5` |
| Non-functional | 出手後不可改軌跡 |
| Edge cases | 無解角度；極近距離；反手 |
| Acceptance criteria | 45 格與事前批准矩陣差 ≤ 2 個百分點；P1 驗收 c=0 的 15 格，P2 驗收其餘 30 格；trace 顯示各因子；不可由輸出倒推目標 |
| Test case | TC-PHYS-006 |
| Verification | 模擬 |
| Evidence | E1、E2、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-007 — 傳球及攔截

| 欄位 | 內容 |
|---|---|
| Description | 傳球及攔截。三種傳球、移動目標、手部幾何攔截 |
| Purpose | 可信傳球 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-PHYS-004 |
| Functional spec | 三種傳球、移動目標、手部幾何攔截；詳見 `07 §7` |
| Non-functional | 求解 ≤ 3 iteration |
| Edge cases | 接球者改向；出界 |
| Acceptance criteria | 空位傳接成功 ≥ 97%（合理距離）；攔截可由 trace 重現 |
| Test case | TC-PHYS-007 |
| Verification | 模擬 |
| Evidence | E1、E2 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-008 — 阻攻、抄截、爭球

| 欄位 | 內容 |
|---|---|
| Description | 阻攻、抄截、爭球。手部 capsule 決定接觸；BLOCKED 撤銷 shot_id |
| Purpose | 公平身體對抗 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-PHYS-004 |
| Functional spec | 手部 capsule 決定接觸；BLOCKED 撤銷 shot_id；詳見 `07 §4` |
| Non-functional | 無位置優先偏差 |
| Edge cases | 同 tick 入球；goaltending；入樽受封；buzzer |
| Acceptance criteria | TOI 不同及相同的全排列均符合 07 §4 優先表；合法封阻與 goaltending 各有正例 |
| Test case | TC-PHYS-008 |
| Verification | 模擬 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-009 — 角色移動及接觸

| 欄位 | 內容 |
|---|---|
| Description | 角色移動及接觸。加速、煞停、重心、capsule 分離與推擠 |
| Purpose | 重量感而不失控 |
| Priority／Phase | P0／P1、P2 |
| Dependencies | — |
| Functional spec | 加速、煞停、重心、capsule 分離與推擠；詳見 `07 §8` |
| Non-functional | 輸入 ≤ 1 tick 生效 |
| Edge cases | 三人擠壓；邊線 |
| Acceptance criteria | 穿透 P95 ≤ 3 cm；無 > 0.8 m/s 非動作推移；CR-026 起，持球者較重時可按體重及力量差多推最多 1.8 m/s |
| Test case | TC-PHYS-009 |
| Verification | 單元、模擬 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PHYS-010 — 運球彈道

| 欄位 | 內容 |
|---|---|
| Description | 運球彈道。由手高及單一地面 COR 0.78 反求下壓速度；release、T_air、catch 可跨 clip |
| Purpose | 球手同步 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-001、REQ-ANIM-003 |
| Functional spec | 由手高及單一地面 COR 0.78 反求下壓速度；release、T_air、catch 可跨 clip；詳見 `07 §6` |
| Non-functional | playback 調整 ≤ ±12%，不改彈道 |
| Edge cases | 左右手；轉向；取消；被撞；抄截；暫停 |
| Acceptance criteria | catch_gap P95 ≤ 4 cm、最大 6 cm；左右各 200 次換手 ≥ 95% 由指定手接住，其餘為有原因的 LOOSE；無跳位 |
| Test case | TC-PHYS-010 |
| Verification | 模擬＋影片 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

## ANIM — 動畫

### REQ-ANIM-001 — 標準 humanoid pipeline

| 欄位 | 內容 |
|---|---|
| Description | 標準 humanoid pipeline。統一骨名、比例、軸向、root、retarget |
| Purpose | 避免素材失配 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | 統一骨名、比例、軸向、root、retarget；詳見 `06 §2,4` |
| Non-functional | 匯入可重覆 |
| Edge cases | 缺手指；A/T pose |
| Acceptance criteria | 同一 clip 於兩種體型通過自動匯入檢查 |
| Test case | TC-ANIM-001 |
| Verification | 自動＋人手 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-002 — 時序由資料主導

| 欄位 | 內容 |
|---|---|
| Description | 時序由資料主導。ActionClipData 提供接觸時刻與手位 |
| Purpose | 動畫不控制規則 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-ANIM-001 |
| Functional spec | ActionClipData 提供接觸時刻與手位；詳見 `06 §2` |
| Non-functional | Headless 可運行 |
| Edge cases | 跳幀；缺 clip |
| Acceptance criteria | 30/60/120 render FPS 的 sim event 完全相同 |
| Test case | TC-ANIM-002 |
| Verification | 整合測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-003 — 掌球接觸

| 欄位 | 內容 |
|---|---|
| Description | 掌球接觸。接觸窗依附、手 IK、手指 pose |
| Purpose | 最高視覺風險 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-ANIM-002 |
| Functional spec | 接觸窗依附、手 IK、手指 pose；詳見 `06 §3; 07 §6` |
| Non-functional | IK 修正 ≤ 6 cm |
| Edge cases | 高低身形；左手 |
| Acceptance criteria | palm_surface_error P95 ≤ 2 cm、最大 4 cm，ik_correction ≤ 6 cm，兩者分開量度；Owner 影片評分 ≥ 3/5 |
| Test case | TC-ANIM-003 |
| Verification | 數值＋真人 |
| Evidence | E1、E3、E4、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-004 — 腳步 grounding

| 欄位 | 內容 |
|---|---|
| Description | 腳步 grounding。步幅配合、foot IK、專用急停 |
| Purpose | 消除滑行 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-ANIM-001 |
| Functional spec | 步幅配合、foot IK、專用急停；詳見 `06 §3` |
| Non-functional | IK 不超伸 |
| Edge cases | 急轉；身高兩端 |
| Acceptance criteria | 腳鎖定滑動 P95 ≤ 3 cm |
| Test case | TC-ANIM-004 |
| Verification | 數值＋影片 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-005 — 動作取消及銜接

| 欄位 | 內容 |
|---|---|
| Description | 動作取消及銜接。每動作定義 cancel、blend、exit pose |
| Purpose | 流暢及反應 |
| Priority／Phase | P0／P1、P2 |
| Dependencies | REQ-ANIM-002 |
| Functional spec | 每動作定義 cancel、blend、exit pose；詳見 `06 §2–3` |
| Non-functional | blend 3–8f |
| Edge cases | 受撞；連續 buffer |
| Acceptance criteria | 無 T-pose；pelvis_residual（扣除 root 位移）單 tick ≤ 5 cm |
| Test case | TC-ANIM-005 |
| Verification | 自動掃描 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-006 — 跳投

| 欄位 | 內容 |
|---|---|
| Description | 跳投。起跳、出手、落地配合 motor 及時機 |
| Purpose | 核心手感 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-ANIM-003、REQ-PHYS-006 |
| Functional spec | 起跳、出手、落地配合 motor 及時機；詳見 `06 §3` |
| Non-functional | 視覺與 sim release ≤ 1 render frame |
| Edge cases | 早放；被干擾 |
| Acceptance criteria | 離地觸地誤差 ≤ 1 tick；release gap 合格 |
| Test case | TC-ANIM-006 |
| Verification | 數值＋影片 |
| Evidence | E1、E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-007 — 上籃

| 欄位 | 內容 |
|---|---|
| Description | 上籃。左右手、起步腳、板面出手 |
| Purpose | 近框核心 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-ANIM-003 |
| Functional spec | 左右手、起步腳、板面出手；詳見 `06 §3` |
| Non-functional | warp 在批准範圍 |
| Edge cases | 距離不足；被封 |
| Acceptance criteria | 40 個事前標註起點：32 個合法全部完成上籃，零誤差時全部計分；8 個非法全部拒絕或改招；無瞬移 |
| Test case | TC-ANIM-007 |
| Verification | 自動＋影片 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-008 — 入樽觸框

| 欄位 | 內容 |
|---|---|
| Description | 入樽觸框。可達性、root warp、手至框、RIM_OVER 至 RELEASE 時序、向下釋放 |
| Purpose | 驗證最難接觸 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-ANIM-003、REQ-PHYS-003 |
| Functional spec | 可達性、root warp、手至框、RIM_OVER 至 RELEASE 時序、向下釋放；詳見 `06 §3; 07 §5` |
| Non-functional | 水平修正 ≤ 0.35 m、旋轉 ≤ 20°；release 偏移 ≤ 0.08 m |
| Edge cases | 不可達；半途受阻 |
| Acceptance criteria | 30 個合法起點全部入樽、各計一次 2 分且手至目標 ≤ 5 cm；10 個非法起點不入樽；6 個受封案例轉 LOOSE 且不計分 |
| Test case | TC-ANIM-008 |
| Verification | 自動＋影片 |
| Evidence | E1、E3、E4、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-009 — MVP 動作覆蓋

| 欄位 | 內容 |
|---|---|
| Description | MVP 動作覆蓋。完成 70–95 個 unique clips 或批准替代 |
| Purpose | 支援完整比賽 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-ANIM-001、REQ-ART-006 |
| Functional spec | 完成 70–95 個 unique clips 或批准替代；詳見 `06 §5` |
| Non-functional | 每 clip 有授權與 metadata |
| Edge cases | 缺角色變體 |
| Acceptance criteria | Inventory 內 P0 動作 100% 可用，fallback 為 0 |
| Test case | TC-ANIM-009 |
| Verification | 清單＋影片 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ANIM-010 — 雙人接觸反應

| 欄位 | 內容 |
|---|---|
| Description | 雙人接觸反應。block、碰撞、設擋、box-out 單人反應配對 |
| Purpose | 對抗可信 |
| Priority／Phase | P1／P2 |
| Dependencies | REQ-ANIM-005、REQ-PHYS-009 |
| Functional spec | block、碰撞、設擋、box-out 單人反應配對；詳見 `06 §3` |
| Non-functional | 不鎖死玩家 |
| Edge cases | 三人接觸；空中取消 |
| Acceptance criteria | 100 次接觸中不合理穿模 ≤ 5 次（人標） |
| Test case | TC-ANIM-010 |
| Verification | 影片評審 |
| Evidence | E4 |
| Status | PROPOSED — 未實作、未驗證 |

## AI — AI

### REQ-AI-001 — 統一 intent

| 欄位 | 內容 |
|---|---|
| Description | 統一 intent。AI、真人、replay 輸出同一 PlayerIntent |
| Purpose | 公平 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-INPUT-001 |
| Functional spec | AI、真人、replay 輸出同一 PlayerIntent；詳見 `08 §1` |
| Non-functional | 無特殊物理通道 |
| Edge cases | AI 接管 |
| Acceptance criteria | AI 控制器沒有 Simulation 寫入能力 |
| Test case | TC-AI-001 |
| Verification | 靜態檢查＋單元 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-002 — 有限感知

| 欄位 | 內容 |
|---|---|
| Description | 有限感知。視野、延遲、誤差、記憶 |
| Purpose | 人性化 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-AI-001 |
| Functional spec | 視野、延遲、誤差、記憶；詳見 `08 §2` |
| Non-functional | 不可讀 input buffer 與未來 seed |
| Edge cases | 離屏；快速換向 |
| Acceptance criteria | 越權讀取測試全拒，包括觸框前讀取反彈預測；反應時間符合等級範圍且無樣本 < 200 ms |
| Test case | TC-AI-002 |
| Verification | 單元、模擬 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-003 — 進攻空間及跑位

| 欄位 | 內容 |
|---|---|
| Description | 進攻空間及跑位。錨點、空切、lift、拆位 |
| Purpose | 隊友會打波 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-AI-004 |
| Functional spec | 錨點、空切、lift、拆位；詳見 `08 §4` |
| Non-functional | 5 Hz 團隊、10 Hz 個人 |
| Edge cases | 玩家霸佔位置；兩人同位 |
| Acceptance criteria | 隊友距離 < 2 m 時間 ≤ 8% |
| Test case | TC-AI-003 |
| Verification | 模擬 |
| Evidence | E1、E2、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-004 — Utility 決策可解釋

| 欄位 | 內容 |
|---|---|
| Description | Utility 決策可解釋。以期望得分比較射、傳、突、重組；進攻籃板率以未命中為條件 |
| Purpose | 合理選擇 |
| Priority／Phase | P0／P2、P3 |
| Dependencies | REQ-AI-002 |
| Functional spec | 以期望得分比較射、傳、突、重組；進攻籃板率以未命中為條件；詳見 `08 §3` |
| Non-functional | 單次更新 ≤ 1 ms（六人攤分）TARGET |
| Edge cases | Shot clock 尾；全部選項差 |
| Acceptance criteria | 100 情境 L4 首兩選項含專家答案 ≥ 80% |
| Test case | TC-AI-004 |
| Verification | 標註情境 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-005 — 擋拆攻防

| 欄位 | 內容 |
|---|---|
| Description | 擋拆攻防。呼叫、設擋、roll/pop、over/under/switch/drop |
| Purpose | 核心戰術 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-AI-003、REQ-AI-006 |
| Functional spec | 呼叫、設擋、roll/pop、over/under/switch/drop；詳見 `08 §4–5` |
| Non-functional | 溝通有延遲 |
| Edge cases | 拒絕掩護；移動擋人 |
| Acceptance criteria | 四種防守均可由情境測試觸發，攻方有對應後續 |
| Test case | TC-AI-005 |
| Verification | 情境＋真人 |
| Evidence | E2、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-006 — 團隊防守

| 欄位 | 內容 |
|---|---|
| Description | 團隊防守。盯人、協防、輪轉、closeout、box-out |
| Purpose | 可信對手 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-AI-002 |
| Functional spec | 盯人、協防、輪轉、closeout、box-out；詳見 `08 §5` |
| Non-functional | 承諾時間防抖動 |
| Edge cases | 兩人同時協防；失位 |
| Acceptance criteria | 場景一、二的正確分支可重現；無人看管 > 1.5 s 的比例按等級遞減 |
| Test case | TC-AI-006 |
| Verification | 模擬 |
| Evidence | E1、E2 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-007 — 籃板及不群聚

| 欄位 | 內容 |
|---|---|
| Description | 籃板及不群聚。落點預測、身位、單一追球者 |
| Purpose | 禁止追球群 |
| Priority／Phase | P0／P2、P3 |
| Dependencies | REQ-PHYS-008、REQ-AI-002 |
| Functional spec | 落點預測、身位、單一追球者；詳見 `08 §5,8,10` |
| Non-functional | 誤差按等級 |
| Edge cases | 長反彈；同時到達 |
| Acceptance criteria | LOOSE 時同隊 > 1 人追球時間 ≤ 10% 且有理由 |
| Test case | TC-AI-007 |
| Verification | 模擬 |
| Evidence | E1、E2 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-008 — 攻守轉換

| 欄位 | 內容 |
|---|---|
| Description | 攻守轉換。球權改變即重分角色並處理 clear |
| Purpose | 節奏 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-AI-007、REQ-CORE-004 |
| Functional spec | 球權改變即重分角色並處理 clear；詳見 `08 §8` |
| Non-functional | ≤ 1 個決策週期 |
| Edge cases | 搶板即被抄 |
| Acceptance criteria | 無角色停留舊 phase > 0.5 s |
| Test case | TC-AI-008 |
| Verification | 模擬 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-009 — 五級難度

| 欄位 | 內容 |
|---|---|
| Description | 五級難度。只改感知、反應、選擇及輪轉 |
| Purpose | 合理挑戰 |
| Priority／Phase | P1／P3、P5 |
| Dependencies | REQ-AI-004、REQ-AI-006 |
| Functional spec | 只改感知、反應、選擇及輪轉；詳見 `08 §6` |
| Non-functional | 無屬性、體力、命中作弊 |
| Edge cases | 不同隊友等級 |
| Acceptance criteria | 每級勝低一級 60–75%（400 場）；物理參數 diff 為零 |
| Test case | TC-AI-009 |
| Verification | 模擬 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-010 — 個性

| 欄位 | 內容 |
|---|---|
| Description | 個性。六個傾向各 −1 至 +1 |
| Purpose | 角色差異 |
| Priority／Phase | P1／P3 |
| Dependencies | REQ-AI-004 |
| Functional spec | 六個傾向各 −1 至 +1；詳見 `08 §7` |
| Non-functional | 最多改 0.15 utility |
| Edge cases | 極端組合 |
| Acceptance criteria | 分佈與設定方向一致，且決策品質仍達 AI-004 |
| Test case | TC-AI-010 |
| Verification | 模擬 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-011 — AI 決策可視化

| 欄位 | 內容 |
|---|---|
| Description | AI 決策可視化。顯示意圖、目標、分數、感知及落選原因 |
| Purpose | 可以除錯 |
| Priority／Phase | P0／P2 |
| Dependencies | REQ-AI-004 |
| Functional spec | 顯示意圖、目標、分數、感知及落選原因；詳見 `08 §9` |
| Non-functional | 正式版不可用 |
| Edge cases | 重播中檢視 |
| Acceptance criteria | 任一 tick 可在 60 s 內查明選擇原因 |
| Test case | TC-AI-011 |
| Verification | 人手操作 |
| Evidence | E2、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-012 — 讀取習慣的對手

| 欄位 | 內容 |
|---|---|
| Description | 讀取習慣的對手。按最近公開事件改反制 prior |
| Purpose | 守場重玩性 |
| Priority／Phase | P2／P6 |
| Dependencies | REQ-AI-009 |
| Functional spec | 按最近公開事件改反制 prior；詳見 `08 §6; 00 §6` |
| Non-functional | 不讀輸入；可解釋 |
| Edge cases | 樣本少；故意誤導 |
| Acceptance criteria | 轉變打法 5 回合內 prior 反應；無單一必勝反制 |
| Test case | TC-AI-012 |
| Verification | 模擬 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-013 — 隊友默契

| 欄位 | 內容 |
|---|---|
| Description | 隊友默契。以近 60 次選擋影響隊友預期，不加屬性 |
| Purpose | 獨特賣點 |
| Priority／Phase | P2／P5、P6 |
| Dependencies | REQ-AI-003、REQ-SAVE-001 |
| Functional spec | 以近 60 次選擋影響隊友預期，不加屬性；詳見 `01 §10` |
| Non-functional | Tape 可查看 |
| Edge cases | 少樣本；玩家改風格 |
| Acceptance criteria | 習慣一致時落位提早 ≥ 150 ms；命中、速度不變 |
| Test case | TC-AI-013 |
| Verification | 模擬＋真人 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AI-014 — 籃底不拖延

| 欄位 | 內容 |
|---|---|
| Description | 持球者到達籃底後盡快終結或傳出 |
| Purpose | 真人在籃底多留一刻只會多一個人夾擊；拖延的電腦看似不懂打球 |
| Priority／Phase | P1／P6 |
| Dependencies | REQ-AI-002 |
| Functional spec | 在籃底停留越久，「等待」的評分越低；花式最多一組（CR-035） |
| Non-functional | 不改屬性及命中率 |
| Edge cases | 未出三分線（未清球）、空中不計 |
| Acceptance criteria | L3–L5 共 24 場：籃框 2.2 m 內持球而不射不傳超過 1.5 s 的次數為 0 |
| Test case | TC-AI-014 |
| Verification | 模擬（`tests/accept_ai.gd -- part=014`） |
| Evidence | E1 |
| Status | 模擬達標（rc.15 開發版） |

## ART — 美術與素材

### REQ-ART-001 — Art Bible 核准

| 欄位 | 內容 |
|---|---|
| Description | Art Bible 核准。三張視覺目標圖及色彩、材質、比例標準 |
| Purpose | 避免風格漂移 |
| Priority／Phase | P0／P4 |
| Dependencies | — |
| Functional spec | 三張視覺目標圖及色彩、材質、比例標準；詳見 `05` |
| Non-functional | 全部原創 |
| Edge cases | 與現有 IP 相似 |
| Acceptance criteria | Owner 簽署；相似度檢查有紀錄 |
| Test case | TC-ART-001 |
| Verification | 人手審核 |
| Evidence | E4、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ART-002 — 角色正式品質

| 欄位 | 內容 |
|---|---|
| Description | 角色正式品質。六名角色、LOD、表情、髮、服裝 |
| Purpose | Premium anime 目標 |
| Priority／Phase | P0／P4 |
| Dependencies | REQ-ART-001、REQ-ANIM-001 |
| Functional spec | 六名角色、LOD、表情、髮、服裝；詳見 `05 §2,6` |
| Non-functional | 符合 triangle、貼圖及骨預算 |
| Edge cases | 特寫；兩 renderer |
| Acceptance criteria | 真機截圖與目標圖比較，Owner 評分 ≥ 4/5 |
| Test case | TC-ART-002 |
| Verification | 人手＋自動 |
| Evidence | E1、E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ART-003 — Toon shader 雙 renderer

| 欄位 | 內容 |
|---|---|
| Description | Toon shader 雙 renderer。ramp、rim、材質 mask、outline |
| Purpose | 跨平台可行 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | ramp、rim、材質 mask、outline；詳見 `05 §4` |
| Non-functional | 不依賴 compositor 或 normal buffer |
| Edge cases | 暗部；近遠鏡 |
| Acceptance criteria | Mobile 及 Compatibility 基準截圖均獲核准 |
| Test case | TC-ART-003 |
| Verification | 截圖比較 |
| Evidence | E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ART-004 — 正式球場

| 欄位 | 內容 |
|---|---|
| Description | 正式球場。澳門舊區街場四層景深、烘焙光 |
| Purpose | 空間質感 |
| Priority／Phase | P0／P4 |
| Dependencies | REQ-ART-001 |
| Functional spec | 澳門舊區街場四層景深、烘焙光；詳見 `05 §8` |
| Non-functional | 環境可見 ≤ 90k triangles（Balanced） |
| Edge cases | 框前遮擋 |
| Acceptance criteria | 比賽鏡頭無前景遮框；預算及 Owner 審核通過 |
| Test case | TC-ART-004 |
| Verification | 自動＋人手 |
| Evidence | E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ART-005 — VFX 可讀性

| 欄位 | 內容 |
|---|---|
| Description | VFX 可讀性。perfect、dunk、block、trail |
| Purpose | 回饋不遮蓋資訊 |
| Priority／Phase | P1／P4 |
| Dependencies | REQ-UI-001 |
| Functional spec | perfect、dunk、block、trail；詳見 `05 §7; 09 §6` |
| Non-functional | 同屏限制 |
| Edge cases | 減少閃爍模式 |
| Acceptance criteria | 停格測試球及持球者辨認 ≥ 95% |
| Test case | TC-ART-005 |
| Verification | 真人 |
| Evidence | E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ART-006 — 素材授權紀錄

| 欄位 | 內容 |
|---|---|
| Description | 素材授權紀錄。每素材有來源、條款、checksum、Web 許可 |
| Purpose | 合法商業發行 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | 每素材有來源、條款、checksum、Web 許可；詳見 `10 §5,7` |
| Non-functional | release 無 UNVERIFIED |
| Edge cases | 來源下架；條款更新 |
| Acceptance criteria | 隨機抽 20 項（不足則全查）100% 齊全 |
| Test case | TC-ART-006 |
| Verification | 稽核 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-ART-007 — 角色自訂

| 欄位 | 內容 |
|---|---|
| Description | 角色自訂。髮、臉、服裝、鞋組合 |
| Purpose | 個人化 |
| Priority／Phase | P2／P5、P6 |
| Dependencies | REQ-ART-002、REQ-CORE-014 |
| Functional spec | 髮、臉、服裝、鞋組合；詳見 `01A §5` |
| Non-functional | 無數值加成 |
| Edge cases | 穿模組合 |
| Acceptance criteria | 全部合法組合自動截圖，嚴重穿模為 0 |
| Test case | TC-ART-007 |
| Verification | 自動＋人手 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

## INPUT — 輸入

### REQ-INPUT-001 — 輸入抽象

| 欄位 | 內容 |
|---|---|
| Description | 輸入抽象。Touch、pad、鍵鼠轉 PlayerIntent |
| Purpose | 所有來源共用 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | Touch、pad、鍵鼠轉 PlayerIntent；詳見 `09 §1–3` |
| Non-functional | ≤ 1 tick 被 sim 收到 |
| Edge cases | touch cancel；熱插拔 |
| Acceptance criteria | 相同 intent 錄像產生相同結果 |
| Test case | TC-INPUT-001 |
| Verification | 整合測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-INPUT-002 — iPhone 觸控佈局

| 欄位 | 內容 |
|---|---|
| Description | iPhone 觸控佈局。Floating stick、四鍵、手勢 |
| Purpose | 主要平台 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-INPUT-001 |
| Functional spec | Floating stick、四鍵、手勢；詳見 `09 §1–2` |
| Non-functional | 主鍵 ≥ 72 pt；safe area |
| Edge cases | 三指；邊緣手勢；左手模式 |
| Acceptance criteria | 20 次指定操作錯誤 ≤ 1；無卡鍵 |
| Test case | TC-INPUT-002 |
| Verification | 真機 |
| Evidence | E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-INPUT-003 — 投籃 hold-and-release

| 欄位 | 內容 |
|---|---|
| Description | 投籃 hold-and-release。按住準備、放手決定時機並顯示原因 |
| Purpose | 核心手感 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-INPUT-001、REQ-PHYS-006 |
| Functional spec | 按住準備、放手決定時機並顯示原因；詳見 `09 §4` |
| Non-functional | 窗口以 ms 計，perfect ±25、good ±66；判級用事件時間戳 |
| Edge cases | 未放手；切背景；窗口邊界 ±0.1 ms；無時間戳 |
| Acceptance criteria | 30／60／120 FPS 注入判級 100% 一致；真機時間戳誤差 P95 ≤ 4 ms，按 09 §4 儀器及誤差預算量度；Owner 真機 50 球手感 ≥ 4/5 |
| Test case | TC-INPUT-003 |
| Verification | 模擬＋真機 |
| Evidence | E1、E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-INPUT-004 — 動作 buffer 及 queued intent

| 欄位 | 內容 |
|---|---|
| Description | 動作 buffer 及 queued intent。身體窗口 buffer 8 ticks；球在空中時 queued intent 保留至 catch；不可能者即時拒絕 |
| Purpose | 減少漏招 |
| Priority／Phase | P1／P1、P2 |
| Dependencies | REQ-INPUT-001 |
| Functional spec | 身體窗口 buffer 8 ticks；球在空中時 queued intent 保留至 catch；不可能者即時拒絕；詳見 `01 §4; 09 §2.1` |
| Non-functional | 回饋 ≤ 50 ms 開始 |
| Edge cases | 相反輸入；轉換球權；接球前放手；同 tick 多鍵；被抄 |
| Acceptance criteria | 09 §2.1 十個案例 100%；過期、已取消或失去球權的輸入不執行；每次按鍵有一個最終結果 |
| Test case | TC-INPUT-004 |
| Verification | 單元測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-INPUT-005 — Controller 與鍵鼠

| 欄位 | 內容 |
|---|---|
| Description | Controller 與鍵鼠。完整比賽可操作並重映射 |
| Purpose | 桌面及 iPad |
| Priority／Phase | P1／P2 |
| Dependencies | REQ-INPUT-001 |
| Functional spec | 完整比賽可操作並重映射；詳見 `09 §3` |
| Non-functional | 提示圖即時更新 |
| Edge cases | 斷線；兩裝置同按 |
| Acceptance criteria | 只用其中一種裝置可完成整場及所有選單 |
| Test case | TC-INPUT-005 |
| Verification | 人手測試 |
| Evidence | E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-INPUT-006 — 自訂及輔助操作

| 欄位 | 內容 |
|---|---|
| Description | 自訂及輔助操作。搬位、大小、透明度、反轉、單按替代 |
| Purpose | 可及性 |
| Priority／Phase | P1／P5 |
| Dependencies | REQ-INPUT-002 |
| Functional spec | 搬位、大小、透明度、反轉、單按替代；詳見 `09 §1,8` |
| Non-functional | 即時預覽及重設 |
| Edge cases | 按鍵重疊；換裝置 |
| Acceptance criteria | 左右反轉及 130% 大小均可完成 tutorial |
| Test case | TC-INPUT-006 |
| Verification | 真機 |
| Evidence | E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

## UI — 介面與鏡頭

### REQ-UI-001 — 比賽 HUD

| 欄位 | 內容 |
|---|---|
| Description | 比賽 HUD。比分、時間、shot clock、體力、控制 |
| Purpose | 清楚狀態 |
| Priority／Phase | P0／P3 |
| Dependencies | REQ-INPUT-002 |
| Functional spec | 比分、時間、shot clock、體力、控制；詳見 `09 §1` |
| Non-functional | 中央清晰區不放 UI |
| Edge cases | 長文字；4:3；瀏海 |
| Acceptance criteria | 裝置截圖矩陣無重疊；尾 5 秒 shot clock 被察覺 ≥ 90% |
| Test case | TC-UI-001 |
| Verification | 截圖＋真人 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-UI-002 — 穩定比賽鏡頭

| 欄位 | 內容 |
|---|---|
| Description | 穩定比賽鏡頭。半場動態跟隨，yaw 及角速度限制 |
| Purpose | 方向一致 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | 半場動態跟隨，yaw 及角速度限制；詳見 `09 §5` |
| Non-functional | LIVE 不切鏡 |
| Edge cases | 籃底；角落；高球 |
| Acceptance criteria | 球及玩家 100% 在畫面內（回放集）；無 > 25°/s yaw |
| Test case | TC-UI-002 |
| Verification | 自動＋真人 |
| Evidence | E1、E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-UI-003 — 選單流程

| 欄位 | 內容 |
|---|---|
| Description | 選單流程。Home、選人、設定、結果、再戰 |
| Purpose | 完整產品 |
| Priority／Phase | P1／P5 |
| Dependencies | REQ-SAVE-001 |
| Functional spec | Home、選人、設定、結果、再戰；詳見 `09 §7` |
| Non-functional | 結果至下一場 ≤ 8 s |
| Edge cases | Back；失敗載入 |
| Acceptance criteria | 每個畫面可由 touch 及 pad 完成，無死路 |
| Test case | TC-UI-003 |
| Verification | 自動＋人手 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-UI-004 — 無障礙

| 欄位 | 內容 |
|---|---|
| Description | 無障礙。色覺、字體、震動、閃光、輔助 |
| Purpose | 擴大可玩性 |
| Priority／Phase | P1／P5、P7 |
| Dependencies | REQ-UI-001 |
| Functional spec | 色覺、字體、震動、閃光、輔助；詳見 `09 §8` |
| Non-functional | 重要資訊不只靠顏色 |
| Edge cases | 150% 中文字 |
| Acceptance criteria | 三種色覺模擬可分隊；減震時資訊仍完整 |
| Test case | TC-UI-004 |
| Verification | 截圖＋真人 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-UI-005 — 本地化

| 欄位 | 內容 |
|---|---|
| Description | 本地化。繁中、英，之後日文、簡中 |
| Purpose | 發行 |
| Priority／Phase | P2／P7 |
| Dependencies | REQ-UI-003 |
| Functional spec | 繁中、英，之後日文、簡中；詳見 `09 §8` |
| Non-functional | 無硬編碼字串 |
| Edge cases | 字體缺字；複數 |
| Acceptance criteria | 每語言截圖無缺字、截斷 |
| Test case | TC-UI-005 |
| Verification | 自動截圖 |
| Evidence | E1、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-UI-006 — Tape 賽後拆解

| 欄位 | 內容 |
|---|---|
| Description | Tape 賽後拆解。自動選 1–3 回合重播並解釋 |
| Purpose | 原創特色與學習 |
| Priority／Phase | P2／P5 |
| Dependencies | REQ-QA-002、REQ-AI-011 |
| Functional spec | 自動選 1–3 回合重播並解釋；詳見 `00 §6` |
| Non-functional | ≤ 60 s |
| Edge cases | 沒有關鍵回合；切背景 |
| Acceptance criteria | 回合可由 trace 證明；≥ 70% 測試者說出一項改善 |
| Test case | TC-UI-006 |
| Verification | 整合＋真人 |
| Evidence | E2、E4 |
| Status | PROPOSED — 未實作、未驗證 |

## AUDIO — 音訊

### REQ-AUDIO-001 — 球及動作聲音同步

| 欄位 | 內容 |
|---|---|
| Description | 球及動作聲音同步。運球、框、板、網、鞋、落地 |
| Purpose | 重量與回饋 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-001 |
| Functional spec | 運球、框、板、網、鞋、落地；詳見 `09 §6` |
| Non-functional | 事件至播放提交 ≤ 50 ms TARGET |
| Edge cases | 多次框彈；語音上限 |
| Acceptance criteria | 指定 30 個接觸均只觸發一次正確聲音 |
| Test case | TC-AUDIO-001 |
| Verification | Trace＋真機 |
| Evidence | E2、E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AUDIO-002 — Web 音訊路徑

| 欄位 | 內容 |
|---|---|
| Description | Web 音訊路徑。輕觸解鎖；sample 素材預先混好 |
| Purpose | 避免 Safari 限制及崩潰 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-AUDIO-001 |
| Functional spec | 輕觸解鎖；sample 素材預先混好；詳見 `09 §6; 19 §2` |
| Non-functional | 不依賴 effects |
| Edge cases | 背景；靜音；中斷 |
| Acceptance criteria | iPhone Safari 連續 15 分鐘無重載，恢復後可播 |
| Test case | TC-AUDIO-002 |
| Verification | 真機 |
| Evidence | E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-AUDIO-003 — 音樂、觀眾與混音

| 欄位 | 內容 |
|---|---|
| Description | 音樂、觀眾與混音。狀態式音樂、觀眾層、優先次序 |
| Purpose | 氣氛 |
| Priority／Phase | P1／P4 |
| Dependencies | REQ-AUDIO-001、REQ-ART-006 |
| Functional spec | 狀態式音樂、觀眾層、優先次序；詳見 `09 §6` |
| Non-functional | 可分項調整 |
| Edge cases | 手機喇叭；音樂靜音 |
| Acceptance criteria | 聽測不蓋過球及提示；授權齊全 |
| Test case | TC-AUDIO-003 |
| Verification | 真人 |
| Evidence | E4 |
| Status | PROPOSED — 未實作、未驗證 |

## PERF — 效能

### REQ-PERF-001 — iPhone 原生 60 FPS

| 欄位 | 內容 |
|---|---|
| Description | iPhone 原生 60 FPS。基線 iPhone release build |
| Purpose | 主要效能要求 |
| Priority／Phase | P0／P1、P4 |
| Dependencies | REQ-ART-003 |
| Functional spec | 基線 iPhone release build；詳見 `12 §2–3` |
| Non-functional | 12 §3 原生 pacing：P95、P99 的 k = m（60 Hz 為 1、120 Hz 為 2），late frame ≤ 1 次／分鐘；可變刷新率須附原始時戳 |
| Edge cases | 低電；發熱；特效 |
| Acceptance criteria | 三段固定 replay 均達標；P1 用效能替身，P4 用正式素材；沒有真機證據即 PENDING |
| Test case | TC-PERF-001 |
| Verification | 真機 |
| Evidence | E3、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PERF-002 — 長時間穩定

| 欄位 | 內容 |
|---|---|
| Description | 長時間穩定。30、60 分鐘連續比賽 |
| Purpose | 發熱及洩漏 |
| Priority／Phase | P0／P4 |
| Dependencies | REQ-PERF-001 |
| Functional spec | 30、60 分鐘連續比賽；詳見 `12 §6` |
| Non-functional | 記憶體增幅 ≤ 5% |
| Edge cases | 切背景；多次重開 |
| Acceptance criteria | 最後 5 分鐘仍達 P95；無崩潰 |
| Test case | TC-PERF-002 |
| Verification | 真機 |
| Evidence | E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PERF-003 — 輸入延遲

| 欄位 | 內容 |
|---|---|
| Description | 輸入延遲。量度觸控至可見變化 |
| Purpose | 即時感 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-INPUT-002 |
| Functional spec | 量度觸控至可見變化；詳見 `12 §3` |
| Non-functional | 原生 P95 ≤ 80 ms；Web ≤ 120 ms |
| Edge cases | 掉幀；60/120 Hz |
| Acceptance criteria | 高速攝影 ≥ 30 次樣本達標 |
| Test case | TC-PERF-003 |
| Verification | 真機 |
| Evidence | E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PERF-004 — 畫質等級

| 欄位 | 內容 |
|---|---|
| Description | 畫質等級。Performance、Balanced、Quality 與 adaptive |
| Purpose | 跨裝置 |
| Priority／Phase | P1／P4 |
| Dependencies | REQ-PERF-001 |
| Functional spec | Performance、Balanced、Quality 與 adaptive；詳見 `12 §5` |
| Non-functional | 不改 gameplay |
| Edge cases | 切換抖動 |
| Acceptance criteria | 三級 simulation hash 相同；降級次序正確 |
| Test case | TC-PERF-004 |
| Verification | 整合＋真機 |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-PERF-005 — 記憶體、大小、載入

| 欄位 | 內容 |
|---|---|
| Description | 記憶體、大小、載入。量度各平台預算 |
| Purpose | 可安裝及 Web 可載入 |
| Priority／Phase | P0／P1、P5 |
| Dependencies | REQ-ART-006 |
| Functional spec | 量度各平台預算；詳見 `12 §3` |
| Non-functional | 見 12 §3 |
| Edge cases | 首次、熱啟動；弱網 |
| Acceptance criteria | 未超過平台表的上限 |
| Test case | TC-PERF-005 |
| Verification | 真機、CI |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

## SAVE — 存檔與復原

### REQ-SAVE-001 — 版本化安全存檔

| 欄位 | 內容 |
|---|---|
| Description | 版本化安全存檔。checksum、原子替換、兩代備份、migration |
| Purpose | 保護進度 |
| Priority／Phase | P0／P5 |
| Dependencies | — |
| Functional spec | checksum、原子替換、兩代備份、migration；詳見 `04 §11` |
| Non-functional | 中斷寫入可恢復 |
| Edge cases | 滿碟；舊版；新版 |
| Acceptance criteria | 1,000 次中斷注入無可恢復資料遺失 |
| Test case | TC-SAVE-001 |
| Verification | Fuzz |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-SAVE-002 — 存檔不含平台路徑

| 欄位 | 內容 |
|---|---|
| Description | 存檔不含平台路徑。只存穩定 id 及 schema |
| Purpose | 跨平台 |
| Priority／Phase | P1／P5 |
| Dependencies | REQ-SAVE-001 |
| Functional spec | 只存穩定 id 及 schema；詳見 `04 §11` |
| Non-functional | UTF-8、大小有限 |
| Edge cases | 移除內容 id |
| Acceptance criteria | iOS、macOS、Web 互相匯入成功 |
| Test case | TC-SAVE-002 |
| Verification | 整合 |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-SAVE-003 — App lifecycle

| 欄位 | 內容 |
|---|---|
| Description | App lifecycle。進背景即暫停、放開輸入並保存 |
| Purpose | 手機中斷 |
| Priority／Phase | P0／P1、P5 |
| Dependencies | REQ-INPUT-001 |
| Functional spec | 進背景即暫停、放開輸入並保存；詳見 `04 §11` |
| Non-functional | 恢復先顯示暫停 |
| Edge cases | 來電；鎖屏；殺程序 |
| Acceptance criteria | 各中斷 20 次無卡鍵、錯分或死鎖 |
| Test case | TC-SAVE-003 |
| Verification | 真機 |
| Evidence | E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-SAVE-004 — Web 存檔持久提示

| 欄位 | 內容 |
|---|---|
| Description | Web 存檔持久提示。偵測、請求 persistent、匯出碼 |
| Purpose | IndexedDB 可被清除 |
| Priority／Phase | P1／P5 |
| Dependencies | REQ-SAVE-001、REQ-WEB-001 |
| Functional spec | 偵測、請求 persistent、匯出碼；詳見 `19 §6` |
| Non-functional | 不聲稱永久保存 |
| Edge cases | 私隱模式；另一 URL |
| Acceptance criteria | 清除 storage 後可用存檔碼恢復 |
| Test case | TC-SAVE-004 |
| Verification | 瀏覽器＋真機 |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-SAVE-005 — 原始素材獨立備份

| 欄位 | 內容 |
|---|---|
| Description | 原始素材獨立備份。首個不可重取素材前，按 OD-08 選定方案有獨立副本（另一實體磁碟或加密異地）；P4 正式素材前必須有加密異地副本 |
| Purpose | 防止單碟失效 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-STOR-001 |
| Functional spec | 首個不可重取素材前，按 OD-08 選定方案有獨立副本（另一實體磁碟或加密異地）；P4 正式素材前必須有加密異地副本；詳見 `21 §3–4` |
| Non-functional | RPO 24 h |
| Edge cases | 同一 SSD 假備份；備份碟離線 |
| Acceptance criteria | P1-T00 按選定方案還原測試素材集到新目錄，checksum 100% 相符，植入壞檔被發現；AssetRecord interlock 拒絕沒有備份的不可重取素材；P4 前完成異地還原一次 |
| Test case | TC-SAVE-005 |
| Verification | 還原演練 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

## NET — 連線

### REQ-NET-001 — 合理預留連線

| 欄位 | 內容 |
|---|---|
| Description | 合理預留連線。Intent、固定 tick、可序列化 snapshot、sim/view 分離 |
| Purpose | 避免日後全面重寫 |
| Priority／Phase | P1／P2 |
| Dependencies | REQ-AI-001、REQ-QA-001 |
| Functional spec | Intent、固定 tick、可序列化 snapshot、sim/view 分離；詳見 `Master §17` |
| Non-functional | 不加入網絡 dependency |
| Edge cases | — |
| Acceptance criteria | snapshot round-trip 後繼續 600 tick，hash 一致（同平台） |
| Test case | TC-NET-001 |
| Verification | 整合測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-NET-002 — 線上原型

| 欄位 | 內容 |
|---|---|
| Description | 線上原型。1v1 server-authoritative、prediction、reconciliation |
| Purpose | 驗證未來多人 |
| Priority／Phase | P3／P8 |
| Dependencies | REQ-NET-001、REQ-AI-009 |
| Functional spec | 1v1 server-authoritative、prediction、reconciliation；詳見 `Master §17` |
| Non-functional | 80 ms RTT 可玩 TARGET |
| Edge cases | 丟包；斷線 |
| Acceptance criteria | 另立 spec 後才可驗收；現階段不實作 |
| Test case | TC-NET-002 |
| Verification | 網絡實驗 |
| Evidence | E2、E3、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-NET-003 — AI 接替離線玩家

| 欄位 | 內容 |
|---|---|
| Description | AI 接替離線玩家。斷線後 AI 接管並可交回 |
| Purpose | 完整比賽 |
| Priority／Phase | P3／P8 |
| Dependencies | REQ-NET-002、REQ-AI-001 |
| Functional spec | 斷線後 AI 接管並可交回；詳見 `Master §17` |
| Non-functional | ≤ 1 s |
| Edge cases | 重連期間入球 |
| Acceptance criteria | 另立 spec |
| Test case | TC-NET-003 |
| Verification | 整合測試 |
| Evidence | E1 |
| Status | PROPOSED — 未實作、未驗證 |

## QA — 品質與證據

### REQ-QA-001 — 可重播 simulation

| 欄位 | 內容 |
|---|---|
| Description | 可重播 simulation。Seed＋input＋data hash 重播 |
| Purpose | 除錯及證據 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-PHYS-001 |
| Functional spec | Seed＋input＋data hash 重播；詳見 `11 §3` |
| Non-functional | 同平台、同 build |
| Edge cases | 版本不符；NaN |
| Acceptance criteria | 10,000 tick 重播 hash 一致；不符版本明確拒絕 |
| Test case | TC-QA-001 |
| Verification | 自動 |
| Evidence | E1、E2 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-QA-002 — Trace 及 evidence bundle

| 欄位 | 內容 |
|---|---|
| Description | Trace 及 evidence bundle。事件、AI、物理、snapshot、效能、manifest；包括 T06 A/B 結論 |
| Purpose | 追查 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-QA-001 |
| Functional spec | 事件、AI、物理、snapshot、效能、manifest；包括 T06 A/B 結論；詳見 `11 §3` |
| Non-functional | 預設無個人資料 |
| Edge cases | 磁碟滿；崩潰 |
| Acceptance criteria | 另一 reviewer 只用 bundle 可重現指定缺陷 |
| Test case | TC-QA-002 |
| Verification | 獨立重做 |
| Evidence | E2、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-QA-003 — 需求追蹤

| 欄位 | 內容 |
|---|---|
| Description | 需求追蹤。每需求連到 spec、架構、task、test、AC、證據 |
| Purpose | SDD |
| Priority／Phase | P0／P0 |
| Dependencies | — |
| Functional spec | 每需求連到 spec、架構、task、test、AC、證據；詳見 `02; 15` |
| Non-functional | ID 不重用 |
| Edge cases | 改名；作廢 |
| Acceptance criteria | Traceability 無孤立項目、無失效連結 |
| Test case | TC-QA-003 |
| Verification | 自動檢查 |
| Evidence | E1、E5 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

### REQ-QA-004 — 自動測試 gate

| 欄位 | 內容 |
|---|---|
| Description | 自動測試 gate。Headless 套件在本機及 CI 使用同一命令 |
| Purpose | 防 regression |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | Headless 套件在本機及 CI 使用同一命令；詳見 `11 §1–2` |
| Non-functional | 短套件 ≤ 60 s／分片 |
| Edge cases | 引擎 exit 0 但有 error |
| Acceptance criteria | 故意植入 5 個缺陷全部被攔截 |
| Test case | TC-QA-004 |
| Verification | Mutation 測試 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-QA-005 — 獨立審核

| 欄位 | 內容 |
|---|---|
| Description | 獨立審核。每 Phase 由 Owner 指派的非作者 session／模型審核；作者只交 evidence bundle |
| Purpose | 防止自我批准 |
| Priority／Phase | P0／P0、P1、P2、P3、P4、P5、P6、P7 |
| Dependencies | REQ-QA-003 |
| Functional spec | 每 Phase 由 Owner 指派的非作者 session／模型審核；作者只交 evidence bundle；詳見 `13 §5` |
| Non-functional | 揭露模型及範圍 |
| Edge cases | Reviewer 不同意 |
| Acceptance criteria | 審核報告存在於 docs/reviews，註明 reviewer、模型、commit；重做 ≥ 20% AC 及全部 S0 相關 AC；所有阻擋項有處置 |
| Test case | TC-QA-005 |
| Verification | 審核 |
| Evidence | E5 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

## WEB — Web 與版本

### REQ-WEB-001 — Web／原生共用 gameplay

| 欄位 | 內容 |
|---|---|
| Description | Web／原生共用 gameplay。同一 simulation、AI、data、UI logic；差異經 Platform／Quality |
| Purpose | 雙平台目標 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-INPUT-001、REQ-PHYS-001 |
| Functional spec | 同一 simulation、AI、data、UI logic；差異經 Platform／Quality；詳見 `19 §3` |
| Non-functional | sim 及 ai 無平台分支 |
| Edge cases | WASM 浮點差 |
| Acceptance criteria | 同一份原始碼匯出兩平台；靜態檢查通過 |
| Test case | TC-WEB-001 |
| Verification | 靜態、匯出 |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-WEB-002 — iPhone Safari 可玩

| 欄位 | 內容 |
|---|---|
| Description | iPhone Safari 可玩。單線程 WebGL2 build |
| Purpose | Owner 遠端測試 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-WEB-001、REQ-AUDIO-002 |
| Functional spec | 單線程 WebGL2 build；詳見 `19 §8` |
| Non-functional | 15 分鐘無重載；12 §3 pacing；穩定 30 模式待 OD-12 |
| Edge cases | 旋轉；背景；工具列 |
| Acceptance criteria | 按 19 §8 清單全部通過；60 模式未達而穩定 30 時記 PENDING，Owner 批准 fallback 前不算通過 |
| Test case | TC-WEB-002 |
| Verification | 真機 |
| Evidence | E3、E4 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-WEB-003 — 不可變版本及 cache

| 欄位 | 內容 |
|---|---|
| Description | 不可變版本及 cache。artifact_digest 目錄、version.json、逐檔 hash、loader 核對 |
| Purpose | 確保測對版本 |
| Priority／Phase | P0／P1 |
| Dependencies | REQ-WEB-001 |
| Functional spec | artifact_digest 目錄、version.json、逐檔 hash、loader 核對；詳見 `19 §5` |
| Non-functional | 入口 no-store |
| Edge cases | 同 SHA 重建；混版；部分更新；回滾；離線 |
| Acceptance criteria | 舊→新→回滾 10 次，digest、SHA 與檔案一致；同 SHA 重建不撞目錄；混版及缺檔全部拒絕啟動 |
| Test case | TC-WEB-003 |
| Verification | 瀏覽器自動＋真機 |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-WEB-004 — 受控 Preview pipeline

| 欄位 | 內容 |
|---|---|
| Description | 受控 Preview pipeline。固定工具鏈、匯出、驗證；Owner 親手發布已核對 digest |
| Purpose | 遠端測試 |
| Priority／Phase | P1／P1 |
| Dependencies | REQ-WEB-003、REQ-QA-004、REQ-GOV-002 |
| Functional spec | 固定工具鏈、匯出、驗證；Owner 親手發布已核對 digest；詳見 `20` |
| Non-functional | Repo 永久 PRIVATE；GitHub 不存部署 token |
| Edge cases | 壞產物；重複觸發 |
| Acceptance criteria | 每次部署對應一項 Owner 書面批准及 digest；一次批准只產生一次部署；repo 內容不可公開讀取 |
| Test case | TC-WEB-004 |
| Verification | 部署紀錄稽核 |
| Evidence | E1、E5 |
| Status | PROPOSED — 未實作、未驗證 |

### REQ-WEB-005 — Build identity

| 欄位 | 內容 |
|---|---|
| Description | Build identity。版本、build_uid、SHA、commit 時間、平台、引擎、畫質、環境；artifact_digest 由 manifest 提供 |
| Purpose | 知道測試哪個版本 |
| Priority／Phase | P0／P1 |
| Dependencies | — |
| Functional spec | 版本、build_uid、SHA、commit 時間、平台、引擎、畫質、環境；artifact_digest 由 manifest 提供；詳見 `19 §5; 20 §3` |
| Non-functional | 由 build 產生，不可人手輸入 |
| Edge cases | dirty tree |
| Acceptance criteria | About 與 artifact manifest 100% 相同；digest 可重算；dirty build 有標示 |
| Test case | TC-WEB-005 |
| Verification | 自動＋截圖 |
| Evidence | E1、E3 |
| Status | PROPOSED — 未實作、未驗證 |

## STOR — 儲存

### REQ-STOR-001 — 外置 SSD 身份核對

| 欄位 | 內容 |
|---|---|
| Description | 外置 SSD 身份核對。按 UUID、mount、external、可寫、repo 路徑檢查 |
| Purpose | 防止寫錯磁碟 |
| Priority／Phase | P0／P0 |
| Dependencies | — |
| Functional spec | 按 UUID、mount、external、可寫、repo 路徑檢查；詳見 `16 §4` |
| Non-functional | 只讀、≤ 5 s |
| Edge cases | SSD 缺失；同名磁碟 |
| Acceptance criteria | 正確磁碟 PASS；模擬 UUID 不符及路徑不存在均拒絕寫入 |
| Test case | TC-STOR-001 |
| Verification | 唯讀核對；P1 自動測試 |
| Evidence | E1 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

### REQ-STOR-002 — 大型素材政策

| 欄位 | 內容 |
|---|---|
| Description | 大型素材政策。A/B/C/D 分類、manifest、LFS 觸發點 |
| Purpose | 避免 Git 膨脹及收費 |
| Priority／Phase | P0／P0 |
| Dependencies | REQ-STOR-001 |
| Functional spec | A/B/C/D 分類、manifest、LFS 觸發點；詳見 `18` |
| Non-functional | 無未批准費用 |
| Edge cases | 100 MB 檔；授權禁止上載 |
| Acceptance criteria | repo 無秘密、build、> 10 MB 檔；LFS 未啟用 |
| Test case | TC-STOR-002 |
| Verification | 掃描 |
| Evidence | E1 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

## GOV — 治理與基礎設施

### REQ-GOV-001 — Private GitHub 基線

| 欄位 | 內容 |
|---|---|
| Description | Private GitHub 基線。penny323mo/street-kings，main，無 force push |
| Purpose | 版本及異地副本 |
| Priority／Phase | P0／P0 |
| Dependencies | REQ-STOR-001 |
| Functional spec | penny323mo/street-kings，main，無 force push；詳見 `17` |
| Non-functional | 永久 private；只有 Owner 可另行決定 |
| Edge cases | 同名 repo；push 失敗 |
| Acceptance criteria | API 顯示 PRIVATE；local HEAD＝remote HEAD |
| Test case | TC-GOV-001 |
| Verification | API 讀回 |
| Evidence | E1 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

### REQ-GOV-002 — Vercel 只連結不部署

| 欄位 | 內容 |
|---|---|
| Description | Vercel 只連結不部署。正確 team、repo、root `web`、output `public`、保護 |
| Purpose | 準備 preview |
| Priority／Phase | P0／P0 |
| Dependencies | REQ-GOV-001 |
| Functional spec | 正確 team、repo、root `web`、output `public`、保護；詳見 `20 §2` |
| Non-functional | 部署數為 0 |
| Edge cases | push 觸發；設定漂移 |
| Acceptance criteria | API 讀回設定；連結及其後 push 均無 deployment |
| Test case | TC-GOV-002 |
| Verification | API 讀回 |
| Evidence | E1 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

### REQ-GOV-003 — Phase 授權閘

| 欄位 | 內容 |
|---|---|
| Description | Phase 授權閘。Owner 明確批准才進下一 phase；agent 不可自批 |
| Purpose | 防止越權 |
| Priority／Phase | P0／P0 |
| Dependencies | — |
| Functional spec | Owner 明確批准才進下一 phase；agent 不可自批；詳見 `13 §4` |
| Non-functional | 授權寫入 decisions |
| Edge cases | 含糊「繼續」 |
| Acceptance criteria | 無 Owner 紀錄時沒有下一 phase 的 commit |
| Test case | TC-GOV-003 |
| Verification | 稽核 |
| Evidence | E5 |
| Status | PHASE 0 部分已執行，等待獨立覆審 |

## 附錄 — 功能規格範本
`SPEC-<AREA>-<NNN>` 必須有：對應 REQ、背景、行為、資料與介面、狀態轉換、邊界條件、錯誤處理、效能預算、AC 與 TC、證據、未決事項、版本紀錄。未滿足 `13` §2 Definition of Ready 不可開始實作。
