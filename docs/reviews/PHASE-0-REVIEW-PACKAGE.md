# Phase 0 — Independent Review Package

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](../governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

狀態：v0.1（`0e17d9d`）verdict 為 **REWORK**；R1（`736e7ed`）verdict 為 **REWORK — targeted corrections only**；R2 覆審 PENDING。作者不可填寫 verdict。

R2 覆審先讀 [R2 Finding Resolution](PHASE-0-R2-FINDING-RESOLUTION.md) 及 [R2 驗算結果](../evidence/phase0-r2/RESULTS.md)。R1 歷史見 [Finding Resolution Matrix](PHASE-0-R1-FINDING-RESOLUTION.md)、[Change Requests](../change-requests/README.md) 及 [驗算結果](../evidence/phase0-r1/RESULTS.md)。

## 閱讀次序
1. [Master Plan](../PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.2.md) 第 01、27 章、表 K 及 Critical Review。
2. [07](../07-PHYSICS-SPEC.md)、[06](../06-ANIMATION-SPEC.md)、[08](../08-AI-SPEC.md)、[13](../13-MASTER-IMPLEMENTATION-PLAN.md)。
3. [02](../02-MASTER-REQUIREMENTS.md)、[15](../15-TRACEABILITY-MATRIX.md)、[14](../14-RISK-REGISTER.md)。
4. [10](../10-ASSET-REGISTRY.md) 及基礎設施 [16](../16-STORAGE-ARCHITECTURE.md)–[22](../22-CROSS-PLATFORM-COMPATIBILITY.md)。
5. [Infrastructure evidence](../evidence/PHASE-0-INFRASTRUCTURE.md)。

## Checklist

| # | 審查 | 結果 | Finding |
|---:|---|---|---|
| 1 | 兩份指令每章都有交付，沒有靜默縮範圍 | PENDING | |
| 2 | 設計、估算、已核實事實沒有混淆 | PENDING | |
| 3 | 抽查至少 8 個來源 URL 及日期 | PENDING | |
| 4 | 自行重算三個距離的初速及 Euler 偏差 | PENDING | |
| 5 | 自行模擬至少兩格 σ → 命中率 | PENDING | |
| 6 | 球狀態、阻攻、buzzer、goaltending 沒有矛盾 | PENDING | |
| 7 | 動畫 metadata 能否支援同步，缺甚麼資料 | PENDING | |
| 8 | 三個 AI 場景的座標、時序及分支合理 | PENDING | |
| 9 | 架構無循環依賴、雙 authority 或過度工程 | PENDING | |
| 10 | 97 項 AC 可測，P0 數量合理 | PENDING | |
| 11 | P1 tasks 可直接執行，沒有隱藏依賴 | PENDING | |
| 12 | 成本、時間及素材數量沒有過分樂觀 | PENDING | |
| 13 | 素材條款、Web 提取及 AI 訓練風險 | PENDING | |
| 14 | iPhone 與 Web 目標沒有冒充實測 | PENDING | |
| 15 | GitHub private、HEAD 一致、無秘密／大型檔 | PENDING | |
| 16 | Vercel 正確 repo／root、部署數仍為 0 | PENDING | |
| 17 | 沒有 `project.godot`、遊戲程式或正式素材 | PENDING | |
| 18 | G1 失敗條件足以及早停止 | PENDING | |

## 已知研究限制
- CMU 原頁及 FIBA 2026 完整規則未能直接讀到；Adobe Mixamo 官方 FAQ 作者讀取為 HTTP 403，由 Independent Reviewer 直接核對。AN-03 原作者頁在 R1 已讀，包內條款未讀。
- 沒有下載或試用任何動作包；clip 質量和 retarget 難度是判斷。
- 沒有安裝 Godot、Blender、Xcode；沒有任何 iPhone、Safari、renderer 或效能實測。
- 沒有可靠市場收入數據、角色委託報價、商標檢索或法律意見。
- 物理驗算只覆蓋框、板的簡化模型，並未在 Godot 執行。
- 同一作者在一個 session 內完成規劃及自審；自審不算獨立審核。

## R1 覆審附加項

| # | 審查 | 結果 | Finding |
|---:|---|---|---|
| 19 | B1–B4、I1–I5 逐項關閉或退回 | PENDING | |
| 20 | 重跑 `cases.py`、`shots.py`、`check_docs.py` | PENDING | |
| 21 | 目標矩陣是否合理，並確認不是由輸出倒推 | PENDING | |
| 22 | CR-001 至 014 有沒有降低標準 | PENDING | |
| 23 | `main` 及原 tag 不變；deployment 數為 0 | PENDING | |

## R2 覆審附加項

| # | 審查 | 結果 | Finding |
|---:|---|---|---|
| 24 | R2-B1–B4、R2-I1–I5 逐項關閉或退回 | PENDING | |
| 25 | `python3 docs/evidence/phase0-r2/calc/run_all.py` 及 `check_docs.py`，兩者 exit 0 | PENDING | |
| 26 | 自行植入一個缺陷，確認 exit 非 0 | PENDING | |
| 27 | R1 證據目錄與 `736e7ed` 完全相同 | PENDING | |
| 28 | CR-015 至 020 有沒有降低標準，特別是備份選項 | PENDING | |

## Verdict（Reviewer 填寫）
- Reviewer／模型／日期／審核 commit：
- Blocking：
- Important：
- Suggestions：
- 建議：PASS / PASS WITH CONDITIONS / REWORK

## Owner 決定
- 日期／版本／決定／條件：
