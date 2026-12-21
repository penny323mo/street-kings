# ADR-002 — 只用 typed GDScript

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
Godot 4 C# 不支援 Web；extension 在 Web 需要特別編譯及 cross-origin isolation。

## 決定
Gameplay 全用 typed GDScript；GDExtension 預設禁止。

## 替代方案
C#：違反 Web 目標。C++：建置成本及除錯增加。

## 後果
CPU 熱點須早量度。

## 驗證或重評
P1-T15 profile
