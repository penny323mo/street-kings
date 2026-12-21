# ADR-008 — Web 單線程，初期不做 PWA

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
官方預設；iOS 兼容較好；Godot service worker 無自動 cache busting。

## 決定
單線程、HTTPS、一般 cache；PWA 延至 P5 後。

## 替代方案
多線程：可能較快，但有 headers 及 Safari 風險。

## 後果
Web CPU 預算更緊。

## 驗證或重評
P1-T16
