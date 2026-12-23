# Next Actions

最新候選版 `v1.0.0-rc.25`（CR-045：壓腕、收手、落地）。rc.24 和 rc.25 都改了模擬；rc.24 的量度有兩項稍為超標（KI-75），rc.25 要重新量度。沒有 Owner 參與而仍可做的，按次序：
1. 在 rc.25 的凍結副本上量度難度階梯（800）、平衡（600）、`accept_ai`（2,000），記入 RESULTS；超標的組別加量再判斷（KI-75）。
2. KI-77：入球後球會穿過籃下球員的大腿；鬆球碰到身體要彈開。之後逐格檢查運球、抄截、接球和跌倒。
3. 減少網頁版每格的運算時間：沒有單一大項，等 iPhone 真機數字才繼續。
4. KI-72：最低兩級電腦的漏人比例沒有下降，下次改 AI 時再量度。
5. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.25，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
