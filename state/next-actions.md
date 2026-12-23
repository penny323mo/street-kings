# Next Actions

最新候選版 `v1.0.0-rc.14`（CR-029 一場波的起承轉合、CR-030 三個澳門真實球場）。沒有 Owner 參與而仍可做的，按次序：
rc.15 在分支 `feat/rc15`（`../wt-13`）進行中，未上線：
0. 陣容平衡已合格（600 場 × 10 組，42.7–53.3%，SIMULATED）；完整測試 48/48；自己用觸控由選單玩過每個模式（見 CR-035「自行試玩」）。
1. KI-55：新物理下以原版防守重新量度（800 場：L5 0.016%、L4 0.025%，次序正常）；要以 `accept_ai.py matches=2000` 正式確認。另一寫法（把協防收緊）令對手進攻籃板由 31.7% 升至 36.2%，不採用。
2. 難度階梯 `ai_ladder.py matches=1600`（量度中）。
3. 已完成、未發佈：CR-031 至 CR-035，版本號已升。發佈前尚欠：階梯、`accept_ai.py`、與 rc.14 的每格時間比較（加入 `make_room` 後未重新量度）、升版本後再跑一次完整測試。
4. KI-34、KI-35、KI-40；`docs/23` 標為「部分」的項目。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩**（rc.14，兩者均毋須登入）：<https://penny323mo.github.io/street-kings/>、<https://street-kings-penny323s-projects.vercel.app>。等 Owner 確認 KI-24、KI-25、KI-29、KI-38、KI-39、KI-42、KI-53（橫線）的修正，三個球場像不像真實地點（CR-030 T6），以及回報幀數顯示的三個數字（KI-23）。

## 收到回覆後
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
