# Next Actions

`v1.0.0-rc.1` 已建成 private prerelease（commit `7a7b57f`）。沒有 Owner 參與而仍可做的只餘低優先項目，見 `known-issues.md`。

## 需要 Owner
1. **試玩及最終驗收**：macOS 或本機 Web，見 `README.md`。
2. **iPhone 真機**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。
3. **網上試玩網址（KI-19）**：是否准許一次 Production target 部署。未批准前不可使用 `--prod`。

## 收到回覆後
- 准許部署：先修改 `tools/preview.py` 的零部署檢查，部署後立即核對未登入不能讀取，再寫入 `docs/20`。
- 真機結果：更新 `docs/23-VERIFICATION-STATUS.md` 的 13 項待真機。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
