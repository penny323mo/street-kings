# Next Actions

最新候選版 `v1.0.0-rc.20`（CR-040：側滑步、斜行和後退）。沒有 Owner 參與而仍可做的，按次序：
1. 完成 `balance.py matches=600`、`ai_ladder.py matches=800 near`（在 rc.19 的模擬上，rc.20 沒有改模擬）。KI-65：自創全能型仍不合格才調整。
2. 逐樣檢查其餘動作：傳球和接球的姿勢、搶籃板、封阻的起跳和落地。
3. 減少網頁版每格的運算時間（這部 Mac 顯示約 4 毫秒；動畫由 rc.17 起多了約 15%）。
4. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.20，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
