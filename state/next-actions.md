# Next Actions

最新候選版 `v1.0.0-rc.16`（CR-036：球員的鞋和球衣）。完整測試 49/49；三個球場以模擬觸控玩過，沒有錯誤。沒有 Owner 參與而仍可做的，按次序：
1. 上線後補做：rc.16 與 rc.15 的每格時間比較（CR-036 G6，上限 +3%）。
2. KI-55：以 `accept_ai.py matches=2000` 正式確認（rc.15 的模擬程式碼，rc.16 沒有改模擬）；然後 `ai_ladder.py matches=1600 near target=11`。
3. 減少網頁版每格的運算時間（這部 Mac 顯示約 4 毫秒；目標是手機較順）。
4. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。
已完成：rc.15 的難度階梯（相鄰 66.7–72.9%）及每格時間（比 rc.14 +4.6%），見 `docs/08`、`tests/RESULTS.md`。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.16，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
