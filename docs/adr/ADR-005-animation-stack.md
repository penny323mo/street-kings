# ADR-005 — AnimationTree 加 IK 及自製 warp，不用 Motion Matching

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
缺乏連續籃球 mocap；現有 matching addon 為 extension。

## 決定
資料主導時序、分層樹、IK 接觸、按需要 root motion。

## 替代方案
Motion matching：流暢潛力高但資料不足。純程序動畫：可控但易僵硬。

## 後果
Clip metadata 及清理工作多。

## 驗證或重評
P1-T08 至 T13

> 2026-12-22：由 [ADR-013](ADR-013-code-built-characters-and-animator.md) 部分取代。
