# 工作交接

更新：2026-12-22｜框架：Amendment 002（自主連續執行）｜分支：`feature/p1-playable`

## 已可運行
- `game/main.tscn`：標題 → 選單 → 選角 → 1／2／3 人比賽 → 賽果；教學、練習、設定、紀錄、暫停、存檔。
- 三個球場：`macau`、`harbor`、`rooftop`。六名角色。鍵盤、手掣、觸控輸入。合成音效及音樂。
- Web（單執行緒）及 macOS 匯出成功；Web 在 Chrome 啟動至選單，無 console error（AUTOMATED_VERIFIED，桌面 Chrome，非手機）。

## 重建與檢查
- 測試及工具：`tests/README.md`。GDScript 語法：`tools/gdcheck.sh`。
- 素材由 `tools/pipeline/*.py` 產生；中間檔在 `../source-assets/derived/`（不入 git）。改 UI 文字後須重跑 `tools/pipeline/fonts.py`。

## 下一個可執行動作
1. 比賽平衡：封阻約 19%（目標約 10%）、中距離出手偏少、入樽事件分類。
2. 事業模式、Hold the Court、解鎖、挑戰、重播。
3. 瀏覽器實際對局驗證、長時間模擬、效能紀錄；ADR、素材授權登記；PR 合併。

## 環境限制
- 沒有 Xcode：iOS 只可在有 Xcode 後匯出。沒有實體 iPhone 測試。
