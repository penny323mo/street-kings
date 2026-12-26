# Next Actions

更新：2026-12-26。分兩軌進行（[Amendment 004](../docs/governance/AMENDMENT-004-STREET-FOOTBALL.md)）；兩種運動自 `1.1.0-alpha.16` 起在同一個試玩入口。

## 下一個可執行動作
1. **補做的量度**：籃球難度階梯（`ai_ladder.py matches=400 near`），因為 CR-069 改變了防守。不在標準之內就改遊戲，不改標準。
2. **`1.1.0-alpha.20`**：足球運算量（FB-PERF-01）；自由探索第二批（`fb/world`）；足球 KI-85 和加場量度（`fb/sim`）。

## 籃球
- KI-34、KI-35、KI-40、KI-72；`docs/23` 標為「部分」的項目；CORE-012 量度。

## 足球
1. FB-PERF-01：每格運算量 1.38 倍，標準是不高於籃球；較慢的畫面 1.60 倍。
2. KI-87：四對相鄰難度都在 58–75% 之內；第 2 級對第 1 級剛好在上限，加打 200 場覆核（分支 `fb/sim`）。
3. `tests/fb_accept.py`（約 3 小時）：電腦邏輯定案之後才跑；不可在保護時段內。通過才可稱為 beta（「雙運動整合測試」）。

## 自由探索
- 第一批已在 alpha.19。下一批：樹幹和水塔遮住角色時要讓開（上限連續 0.3 秒）、腳滑、船和球衣（分支 `fb/world`）；之後是路環可步行。

## 需要 Owner（不阻擋開發）
1. **試玩**：<https://penny323mo.github.io/street-kings/> 或 <https://street-kings-penny323s-projects.vercel.app>，毋須登入。想知道：手機 4G 能否載入、流暢度、橫線是否消失、點按 0.2 秒作為假動作的分界是否合手、球場像不像真實地點。
2. **iPhone 原生版（120 fps）**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。真機結果會更新 `docs/23-VERIFICATION-STATUS.md`。
3. **最終驗收**：留待成品。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
