# Next Actions

最新候選版 `v1.0.0-rc.14`（CR-029 一場波的起承轉合、CR-030 三個澳門真實球場）。沒有 Owner 參與而仍可做的，按次序：
rc.15 在分支 `feat/rc15`（`../wt-13`）進行中：
0. KI-55：第五級電腦漏人（REQ-AI-006 不合格）。成因已找到（見 `known-issues.md`），正比較幾個寫法；選定後重跑 `accept_ai.py matches=2000` 及難度階梯。
1. 已完成、未發佈：CR-031 觀眾重做、CR-032 重播鏡頭、CR-033 第四面／大招特寫／天空接縫。
2. 發佈 rc.15 前：升版本號、完整測試、自己觸控試玩、幀時間與 rc.14 比較。
3. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.14，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
