# ADR-003 — 原生 Mobile renderer，Web Compatibility

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
Web 只支援 Compatibility；原生 iOS 可用 Metal。

## 決定
兩個 renderer 分開 quality profile 及基準圖；shader 只依賴共同功能。

## 替代方案
全部 Compatibility：較一致但放棄原生能力；如 P1 證明更好可再議。

## 後果
視覺測試增加。

## 驗證或重評
P1-T03、T15、T16

> 2026-12-22：由 [ADR-012](ADR-012-compatibility-renderer-everywhere.md) 取代。
