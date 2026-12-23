# Next Actions

最新候選版 `v1.0.0-rc.17`（CR-038：入球之後的球）。沒有 Owner 參與而仍可做的，按次序：
1. CR-037 跑步和站立的腳步，本機分支 `wip/gait`（`../wt-13`）：慢行和站立時腳在重心下面，向前跑的步頻和離地時間跟真人。餘下：叫球／封阻起手時手腕過度屈曲、`stand` 不平衡次數、`anatomy` 兩項約 1.1%（標準 1%）。
2. rc.17 上線後補做：`balance.py matches=600`、`ai_ladder.py matches=800 near`（死球走位改了）。
3. 減少網頁版每格的運算時間（這部 Mac 顯示約 4 毫秒；目標是手機較順）。
4. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.17，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
