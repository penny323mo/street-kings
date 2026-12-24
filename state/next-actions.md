# Next Actions

由 2026-12-24 起分兩軌進行（Amendment 004，文件在 `feat/football` 分支）。

**籃球**：最新候選版 `v1.0.0-rc.29`（CR-049：運球換手）。
1. rc.30：澳門地圖選場放入籃球版（三個可玩球場，名聲存入存檔，舊存檔照樣可用）。
2. 量度 rc.29 的平衡和難度（凍結副本），電腦較空閒時做。
3. KI-81：接球姿勢。之後逐格檢查接球、跌倒和傳球後煞停；KI-34、KI-35、KI-40、KI-72；`docs/23` 標為「部分」的項目。

**足球**（`feat/football`，`1.1.0-alpha.1`）：第一場可以用觸控玩的比賽已在本機瀏覽器執行。公開測試連結前要完成：
1. 球場三角形減到每個比賽畫面約 22 萬以下（現時約 58 萬）。
2. 鏡頭令玩家控制的球員一直在畫面內。
3. 開波後不可以幾秒就入球；低難度要較容易；花式動作。
4. 完整測試通過，籃球版沒有退步。
測試連結是另一個網址，不會取代現有試玩入口。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.29，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
