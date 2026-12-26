# Next Actions

更新：2026-12-26。分兩軌進行（[Amendment 004](../docs/governance/AMENDMENT-004-STREET-FOOTBALL.md)）；兩種運動自 `1.1.0-alpha.16` 起在同一個試玩入口。

## 方向（Owner，2026-12-26 14:17）
先執遊戲的細節和吸引力，令人想玩、想繼續玩；**暫停所有勝率、入球率的電腦對戰模擬**（難度階梯、分隊、殘局成功率、`tests/fb_accept.py`）。這些量度日後才做，標準不變，亦不會說成已通過。改動仍要有短測試證明有效。工作由實際遊玩和看畫面決定。

## 下一個可執行動作
1. **`1.1.0-alpha.24`**（`feat/alpha24`）：街頭之路的選單畫成一條路；合併 `fb/world` 的圓樹、氹仔滑梯和有人的地點，`fb/feel` 的隊友讓位和龍門鏡頭。
2. **執品質（CR-087 的做法）**：繼續以玩家的路線逐個畫面看，由最先留意到的開始：紀錄和挑戰兩頁、比賽中的提示、暫停、自由探索的按鍵建議。
3. 06:00 之後逐個補跑：`world_weight`、`fb_load`、完整測試、舊連結核對。

## 籃球
- KI-34、KI-35、KI-40、KI-72；`docs/23` 標為「部分」的項目；CORE-012 量度。

## 足球
1. FB-PERF-01：每格運算量是籃球的 1.21–1.24 倍，標準是不高於籃球；較慢的畫面 1.29–1.33 倍。
2. 暫停：`tests/fb_accept.py`（通過才可稱為 beta）、足球電腦識時間、KI-85、KI-94。

## 自由探索
- 遮擋物讓開已在 alpha.20，第一次轉身不停頓已在 alpha.21。走動的人、車和黑沙環廣場已在 alpha.22。下一批：圓樹、氹仔滑梯、西灣湖和松山的空地；之後是路環可步行。

## 需要 Owner（不阻擋開發）
1. **試玩**：<https://penny323mo.github.io/street-kings/> 或 <https://street-kings-penny323s-projects.vercel.app>，毋須登入。想知道：手機 4G 能否載入、流暢度、橫線是否消失、點按 0.2 秒作為假動作的分界是否合手、球場像不像真實地點。
2. **iPhone 原生版（120 fps）**：安裝 Xcode，開啟 `../builds/ios/StreetKings.xcodeproj`，選擇自己的 Team，接上手機執行。真機結果會更新 `docs/23-VERIFICATION-STATUS.md`。
3. **最終驗收**：留待成品。

歷史紀錄（全部已由 Amendment 002 §6 決議，不再阻擋）：
P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17
