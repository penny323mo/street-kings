# ADR-012 — 所有平台統一使用 Compatibility renderer

狀態：**ACCEPTED**（Amendment 002 授權；作者決定，未經獨立審核）｜2026-12-22｜取代 ADR-003

## 背景
Web 只支援 Compatibility。遊戲畫面為 toon 著色加預先烘焙的場景光，並不需要 Mobile renderer 的功能。兩套 renderer 代表每個 shader、每張基準圖都要做兩次。

## 決定
Web、macOS、iOS 均用 `gl_compatibility`。

## 後果
- 一套 shader 及截圖基準；Web 測試結果可代表其他平台的畫面。
- 沒有 Metal 專用功能；iOS 經 ANGLE 執行，**真機效能未驗證**。
- 描邊 shader 須對 `PROJECTION_MATRIX[1][1]` 取絕對值，因為 Compatibility 在離屏時該值為負。

## 重評
取得真機後，若 frame time 超出 docs/12 預算。
