# Known Issues（1.0.0-rc.1）

| ID | 等級 | 問題 | 影響 | 處理 |
|---|---|---|---|---|
| KI-01 | 高 | 原始素材只有一份，在外置 SSD | SSD 損壞時要重新下載及重建 | 可由公開網址及 `tools/pipeline` 重建；異地副本需 Owner 決定 |
| KI-02 | 高 | 沒有 iPhone 真機測試 | 60 FPS、觸控、音訊、溫度、Safari 記憶體全部未知 | Owner 以 iPhone 開 Web 版試玩 |
| KI-03 | 高 | 沒有 Xcode 及簽署 | iOS 工程已輸出（`../builds/ios`），但從未編譯，沒有可安裝的 App | 安裝 Xcode，開啟工程，選擇自己的 Team，接上 iPhone 執行 |
| KI-05 | 中 | CMU 條款只由轉換頁引述；原網站在 2026-12-22 再試仍連不上 | Repo 及發行檔現已公開，內含 retarget 後的動作片段 | 本專案用 `gbionics/cmu-fbx`（標明 `cmu-mocap` 條款，RancidMilk 轉換）；4TU 另一份轉換為 CC BY-NC，沒有使用。連上原網站後須直接核對 |
| KI-09 | 中 | repo 沒有 branch protection | 只有流程約束 | — |
| KI-14 | 中 | 沒有真人測試 | 樂趣、難度、教學易用性只有作者判斷及模擬 | Owner 驗收 |
| KI-15 | 低 | 只有繁體中文及英文 | 日文、簡中未做 | 日後 |
| KI-16 | 低 | 多次彈框的球約 0.1% 在不同計算頻率下結果不同（float32 及混沌） | PHYS-003 未達；遊戲固定 240 Hz，不影響對局及重播 | 改用 double 精度才可能消除 |
| KI-17 | 低 | 入樽及換手動作由作者手寫關鍵姿勢，不是動捕；換手腿部仍共用片段；骨架沒有手指 | 近鏡仍有生硬之處；入樽時骨盆移動仍高於 REQ-ANIM-005 的 50 mm／tick | 見 `docs/06` |
| KI-18 | 低 | 手掣已接駁但沒有以實物測試 | 可能有個別按鍵對應問題 | 有手掣時試 |
| KI-19 | 低 | Vercel 網址公開，毋須登入 | Owner 於 2026-12-22 指示取消登入；固定網址指向最新候選版的部署。上載新版後要用 `vercel alias set` 把固定網址指過去 | 恢復登入：`vercel project protection enable street-kings --vercel-authentication` |
| KI-20 | — | `v1.0.0-rc.1` 審查發現 12 項缺陷 | 見 `docs/evidence/release/RESULTS.md` 更正一節 | 全部已修：八項於 rc.2，模擬及輸入四項於 rc.5 |
| KI-21 | 高 | `v1.0.0-rc.1` 貼上有錯字的存檔碼會令遊戲卡死（Godot `decompress_dynamic`） | 要重開遊戲；進度不受影響 | `v1.0.0-rc.2` 已修正 |
| KI-22 | 中 | PR #1–#8 的合併 commit 曾帶有帳戶電郵 | 2026-12-22 按 Owner 批准改寫歷史，所有分支及 tag 已清除；但 GitHub 的 PR 頁及舊 commit id 仍可讀到舊版本 | 要由 Owner 向 GitHub Support 申請清除快取及 PR 參照；之後合併一律在本機以 noreply 身分進行 |
| KI-23 | 中 | Owner 在手機瀏覽器試玩回報 30 FPS（2026-12-22；機型及設定未知，只有一個讀數） | 未達 60 FPS 目標；原因未確定，截圖電量圈為黃色，**推測**是 iOS 低耗電模式把網頁限制在 30 | rc.3 會量度瀏覽器本身的上限，並在幀數顯示列出上限、每幀運算時間及畫質級別；等 Owner 回報 |
| KI-24 | 中 | Owner 第一次試玩回報（2026-12-22，rc.3）：籃網不動；畫質等設定似改不到；衝刺或花式後按射波沒反應；接波時手反轉到身後 | 影響手感 | 已於 rc.5 修正（rc.4 沒有公開）並加入回歸測試 `tests/feel.gd`；**未經 Owner 在手機確認**。「商店」所指畫面待 Owner 說明，遊戲沒有商店 |
| KI-25 | 中 | Owner 第二次回報（2026-12-22，rc.3）：籃網動畫及聲音怪；花式／衝刺接不到其他鍵；海浪紋令三分線看似彎；出手判定不合理；花式沒有作用；衝刺射波只會上籃 | 影響手感 | CR-020 已處理，見 `docs/change-requests/CR-020-PLAY-DEPTH.md`；**未經 Owner 在手機確認** |

已關閉：KI-04（見 `decisions.md` Preview 決定）、KI-07（45 格已在引擎內驗收）、KI-08（以事件時間判級）、KI-10、KI-12。KI-13 併入 KI-02。KI-06、KI-11 不再適用。
