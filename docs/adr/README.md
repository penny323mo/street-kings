# Architecture Decision Records

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](../governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

狀態：`PROPOSED → ACCEPTED → SUPERSEDED / REJECTED`。只有 Owner 可接受。已接受的 ADR 不改寫決定；另開新編號取代。

- ADR-001：引擎採用 Godot 4.7.2，P1 出口重評 4.8.x
- ADR-002：只用 typed GDScript
- ADR-003：原生 Mobile renderer，Web Compatibility
- ADR-004：籃球採用自訂解析式 solver
- ADR-005：AnimationTree 加 IK 及自製 warp，不用 Motion Matching
- ADR-006：固定控制一名球員
- ADR-007：Utility AI 加輕量團隊 tactician
- ADR-008：Web 單線程，初期不做 PWA
- ADR-009：暫不啟用 Git LFS
- ADR-010：GitHub Actions 為日後唯一部署者
- ADR-011：Simulation 與 Presentation 分離
- ADR-012：所有平台統一 Compatibility renderer（取代 ADR-003）
- ADR-013：程式建造角色、自製格式及 animator（部分取代 ADR-005）
- ADR-014：重播以重新模擬實現
- ADR-015：Web 載入器核對每個檔案
- ADR-016：陣容平衡靠機制

ADR-001、002、004、006–009、011 已按 Amendment 002 實作；ADR-010 改為本機單一部署指令（沒有啟用 CI 部署）。

R1 修訂建議附於 ADR-002、004、008、010 文末；R2 建議附於 ADR-002、004。以上為 Phase 0 時的狀態。
