# Next Actions

由 2026-12-24 起分兩軌進行（Amendment 004，文件在 `feat/football` 分支）。

**籃球**：最新候選版 `v1.0.0-rc.28`（CR-048：假投籃、起步、腳掌）。
1. rc.29（CR-049，Owner 指出）：運球時跟着去向和對手換手，分支 `feat/rc29`。
2. 量度平衡和難度：rc.27 的難度階梯因電腦太忙而超時，沒有結果；改在 rc.29 上線後以凍結副本一次過量度。
3. KI-81：關節測試換另一組 seed 時有個別動作剛超出 1%。
4. 之後逐格檢查接球、跌倒和傳球後煞停；KI-34、KI-35、KI-40、KI-72；`docs/23` 標為「部分」的項目。

**足球、澳門地圖、自由探索**：四個 agent 各自在獨立工作區開發（比賽模擬、動作和鏡頭、球場、地圖和自由探索），由主線合併到 `feat/football`。未可玩和未通過回歸測試前，不會放上現有的試玩網址。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.28，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
