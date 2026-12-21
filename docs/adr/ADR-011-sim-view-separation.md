# ADR-011 — Simulation 與 Presentation 分離

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
測試、重播、AI、Web、未來網絡都要求規則不依賴畫面。

## 決定
普通資料模型、PlayerIntent、固定 tick、有序 events；不使用 ECS。

## 替代方案
全放在 CharacterBody node：起步快但難重播及測試。ECS：現階段過度。

## 後果
需內插及球手視覺接合。

## 驗證或重評
P1-T07、T08、P2-T13
