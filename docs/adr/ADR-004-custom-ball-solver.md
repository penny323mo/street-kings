# ADR-004 — 籃球採用自訂解析式 solver

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
籃球形狀固定、接觸物少，但要求預測、headless 及準確框面。

## 決定
60 Hz tick、四 substeps；torus、平面、capsule 碰撞；Jolt 只作裝飾。

## 替代方案
Jolt RigidBody：少寫程式，但預測、薄框及積分控制較弱。命中率預製軌跡：不可信。

## 後果
需自行驗證；不支援任意道具碰撞。

## 驗證或重評
P1-T05、T06
