# ADR-001 — 引擎採用 Godot 4.7.2，P1 出口重評 4.8.x

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
主要開發者是 AI agent、主機 16 GB、Web 強制。4.8-stable 只發布 12 日，並有相關 regression 報告。

## 決定
採用標準版 4.7.2-stable 作 P1 基線；所有環境鎖定同一 binary 及 templates；G1 在同一測試比較最新 4.8.x。

## 替代方案
Unity：素材及 iOS 較成熟，但 agent 維護較差；Unreal：過重且不符 Web。直接用 4.8：有新功能但風險未沉澱。

## 後果
動畫工具較弱；可能於 G1 做一次升級。

## 驗證或重評
OD-01；P1-T15、T16
