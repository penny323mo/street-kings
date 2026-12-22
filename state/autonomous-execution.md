# Autonomous Execution

| 項目 | 值 |
|---|---|
| 授權 | Owner Directive — Amendment 002（2026-12-22） |
| 授權範圍 | Phase 0–7 連續執行、技術及設計決定、分支、PR 合併、private preview |
| 未授權 | 額外開支、公開發行、repo 改 Public、Apple Developer 會籍 |
| 做法 | 需求 → 測試 → 實作 → 執行 → 修正 → 回歸 → 記錄 → 提交 |
| 部署 | 唯一方法：Vercel CLI 由人手指令上載 `../builds/site`；Git 自動部署關閉 |
| 獨立審核 | 沒有進行；全部測試由作者編寫及執行 |

環境缺少而不能以替代品完成：Xcode（iOS 建置）、Apple 簽署、實體 iPhone、真人測試者、高速相機。
