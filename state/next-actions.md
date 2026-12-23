# Next Actions

最新候選版 `v1.0.0-rc.23`（CR-043：介面減少圖形指令、球員標記、貼身讓位）。平衡和難度階梯在 rc.19 至 rc.23 共用的模擬上量度，合格。沒有 Owner 參與而仍可做的，按次序：
1. 減少網頁版每格的運算時間：這部 Mac 的瀏覽器約 4.5 毫秒，3D 畫面約 1.9、人物動作約 0.9；介面已在 CR-043 處理。
2. `weight` 的 W1 在 seed 21 差少許（0.448，標準 0.45）。
3. KI-72：最低兩級電腦的漏人比例沒有下降，下次改 AI 時再量度。
4. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.23，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
