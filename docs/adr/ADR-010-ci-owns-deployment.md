# ADR-010 — GitHub Actions 為日後唯一部署者

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
Vercel 不應處理原生工程，亦要避免雙重部署。

## 決定
Git integration 只連結；關閉自動部署；CI 只上傳驗證後的 web/public。

## 替代方案
Vercel Git build：簡單，但需在 Vercel 裝 Godot 且難設人工 gate。

## 後果
需要管理一個部署 token。

## 驗證或重評
P1-T18，另行授權

## R1 修訂建議 A1（PROPOSED，未批准）
- **原因：** GitHub 的 environment required reviewers 在 private repo 不適用於 Free、Pro、Team；Free 亦沒有 environment secrets 及 branch protection。Repo 必須保持 PRIVATE。
- **改為：** Actions 只建置及驗證；GitHub 不存部署 token；Owner 核對 `artifact_digest` 後親手發布。
- **P1：** 先用同網絡臨時 HTTPS，不需要 Vercel。
- **後果：** 沒有一按即部署；需要 Owner 每次操作。審批以書面紀錄加憑證隔離為準，不是平台強制。
- **決定：** OD-18。現有 Vercel 設定沒有因本修訂改動。
