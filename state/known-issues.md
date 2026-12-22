# Known Issues（1.0.0-rc.1）

| ID | 等級 | 問題 | 影響 | 處理 |
|---|---|---|---|---|
| KI-01 | 高 | 原始素材只有一份，在外置 SSD | SSD 損壞時要重新下載及重建 | 可由公開網址及 `tools/pipeline` 重建；異地副本需 Owner 決定 |
| KI-02 | 高 | 沒有 iPhone 真機測試 | 60 FPS、觸控、音訊、溫度、Safari 記憶體全部未知 | Owner 以 iPhone 開 Web 版試玩 |
| KI-03 | 高 | 沒有 Xcode 及簽署 | iOS 工程已輸出（`../builds/ios`），但從未編譯，沒有可安裝的 App | 安裝 Xcode，開啟工程，選擇自己的 Team，接上 iPhone 執行 |
| KI-05 | 中 | CMU 條款由轉換頁引述，原頁未直接讀到 | 公開發行前應覆核 | 發行前 |
| KI-09 | 中 | repo 沒有 branch protection | 只有流程約束 | — |
| KI-14 | 中 | 沒有真人測試 | 樂趣、難度、教學易用性只有作者判斷及模擬 | Owner 驗收 |
| KI-15 | 低 | 只有繁體中文 | UI-005 未做 | 日後 |
| KI-16 | 低 | 多次彈框的球約 0.1% 在不同計算頻率下結果不同（float32 及混沌） | PHYS-003 未達；遊戲固定 240 Hz，不影響對局及重播 | 改用 double 精度才可能消除 |
| KI-17 | 低 | 入樽及換手動作由作者手寫關鍵姿勢，不是動捕；換手腿部仍共用片段；骨架沒有手指 | 近鏡仍有生硬之處；入樽時骨盆移動仍高於 REQ-ANIM-005 的 50 mm／tick | 見 `docs/06` |
| KI-18 | 低 | 手掣已接駁但沒有以實物測試 | 可能有個別按鍵對應問題 | 有手掣時試 |
| KI-19 | 中 | Vercel 規定 project 的第一次部署必為 Production，之後才可建立 preview | 未有網上試玩網址；部署數仍為 0 | 需要 Owner 授權一次 Production target 部署（按現有設定應受 Vercel 登入保護，部署後即核對），或改用其他途徑。`tools/preview.py` 已備妥 |
| KI-20 | 高 | `v1.0.0-rc.1` 審查發現 12 項缺陷 | 見 `docs/evidence/release/RESULTS.md` 更正一節 | 修正中，於 rc.2 發行；Web 啟動核對已修 |

已關閉：KI-04（見 `decisions.md` Preview 決定）、KI-07（45 格已在引擎內驗收）、KI-08（以事件時間判級）、KI-10、KI-12。KI-13 併入 KI-02。KI-06、KI-11 不再適用。
