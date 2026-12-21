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
