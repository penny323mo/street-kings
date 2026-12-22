# Decisions

## Owner confirmed
| 日期 | 決定 | 來源 |
|---|---|---|
| 2026-12-22 | Phase 0 規劃授權 | Phase 0 指令 |
| 2026-12-22 | 有限基礎設施授權：SSD 資料夾、private GitHub、Vercel link；不部署 | Amendment 001 §1 |
| 2026-12-22 | 所有主要開發內容存於指定外置 SSD | Amendment 001 §2 |
| 2026-12-22 | 原生 iPhone 與 Web 雙目標 | Amendment 001 §7 |
| 2026-12-22 | 授權 Phase 0 R1 文件修訂、離線驗算及 private GitHub 同步；不批准 P1 | R1 remediation 指令 |
| 2026-12-22 | 授權 Phase 0 R2 針對性修訂，沿用 `docs/phase0-r1` 分支及 PR #1；不批准 P1、任何 OD、CR 或 ADR | R2 re-review 指令 §0 |
| 2026-12-22 | GitHub repo 永久 PRIVATE，除非 Owner 日後明確另行決定 | R1 remediation 指令 §一、I2 |

## 待決定
OD-01 至 OD-21，見 Master Plan v0.2 第 27 章（唯一來源）。所有 ADR、CR 均為 PROPOSED。

P1 阻擋集合：OD-01、OD-02、OD-08、OD-10、OD-11、OD-15、OD-16、OD-17

## 執行時作出的可逆選擇
| 選擇 | 原因 |
|---|---|
| Git commit email 使用 GitHub noreply，且只設在本 repo | 原本沒有全域 Git 身份；避免公開私人電郵 |
| 不安裝 Git LFS、Vercel CLI | 未獲安裝授權；Vercel CLI 已存在於 npx cache |
| 新增 REQ-WEB、REQ-STOR、REQ-GOV 類別 | 承載 Amendment 001 |
| 新增 `docs/01A` | 角色內容較多，保留指定編號 |
| R1 將驗算腳本放入 `docs/evidence/phase0-r1/` | v0.1 腳本沒有保存，Reviewer 不能重現；它們不是遊戲程式 |
| R2 使用「v0.2 Revision R2」而不另開 v0.3 檔案 | 避免複製整份 Master；R1 內容可由 commit `736e7ed` 讀回 |
| R1 證據目錄凍結，R2 腳本放入 `docs/evidence/phase0-r2/` | 保留原始失敗證據 |

## Amendment 002（2026-12-22）
Owner 授權 Phase 0–7 連續自主執行，技術決定已下放。OD-01 至 OD-21、CR-001 至 CR-020、ADR-001 至 011 的決議見 `docs/governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md` §6。上文「等待 Owner」為歷史。

## 實作期決定（Amendment 002 授權）
| 日期 | 決定 | 原因 |
|---|---|---|
| 2026-12-22 | ADR-012 至 016 | 統一 renderer、程式生成角色、重算式重播、載入前核對、屬性必須有用 |
| 2026-12-22 | 投籃判級用瀏覽器事件時間 | 低 FPS 時仍公平（docs/09 §4） |
| 2026-12-22 | AI 出手記錄逐次淡化 | 轉打法後五次內會被察覺 |
| 2026-12-22 | PHYS-003 記為未達，不改標準 | 見 KI-16 |
| 2026-12-22 | 階梯測試每組加至 1,600 場 | 400–600 場誤差約 ±4 個百分點，貼線時結果不穩；門檻不變 |
| 2026-12-22 | **Repo 由 Owner 改為 PUBLIC**，取代 AMENDMENT-002 決議 18 及「永久 PRIVATE」 | Owner 自行更改；Agent 仍不可自行更改可見度。推送前加倍檢查秘密及個人資料；合併改在本機以 noreply 身分 `git merge --no-ff` 後推送（GitHub 網上合併會用帳戶電郵，且不接受 noreply 作者） |
| 2026-12-22 | **輕按射波、保留按鍵、提早收球（KI-24）** | Owner 試玩指出按射波沒反應。原設計要求按住及準確放手，並要等球彈回手中；改為輕按即射（時機尚可、不是 perfect，按住仍可爭取 perfect），動作期間的按鍵保留至可執行時。`09 §2.1` 已更新 |
| 2026-12-22 | **Owner 批准改寫 `main` 歷史一次**，只為移除電郵 | 49 個 commit 的內容、日期、作者名、訊息逐一核對不變；43 個 id 改變；Phase 0 tag 不變。改寫前完整備份在 `../backups/`（不在 repo）。此批准不延伸至其他 force push |
| 2026-12-22 | **Owner 批准 GitHub Pages 公開試玩** | `pages.yml` 只可人手啟動，只發布已核對 checksum 的 release；不是 App Store 發行，亦不代表最終驗收 |
| 2026-12-22 | **Owner 指示取消 Vercel 登入** | 只關閉 `street-kings` 一個 project 的 Vercel Authentication；其他 project 沒有改動 |
| 2026-12-22 | iOS 工程以佔位 Team ID 輸出 | 沒有 Xcode 仍可產生工程；簽署由 Owner 在 Xcode 選擇 |
| 2026-12-22 | **Preview（OD-07）：** 只上載自有、CC0、OFL 及 CMU 素材到受 Vercel Authentication 保護的 preview；非商業、免費方案 | Amendment 002 授權 private preview；這些授權均無禁止再分發或 AI 訓練的條款。日後加入有此限制的素材前須停用 |
| 2026-12-22 | **CR-020 操控深度**（Owner：「設計上面嘅你幫我決定」） | 改投籃目標：空位完美必入、時機錯為有方向的失準；花式鍵按方向出招及連招；入樽／上籃由衝刺決定；翻球、歐洲步；六個大招；籃網特寫。舊目標保留在 CR；時機窗口沒有放寬 |
