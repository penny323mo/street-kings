# 20 — CI/CD 與 Vercel

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

版本 0.2（R1 修訂，PROPOSED）｜2026-12-22。**只有設計。** 沒有 workflow、deploy hook 或部署。

## 1. 流程

```mermaid
flowchart LR
  DEV[外置 SSD 開發] --> SPEC[Spec / tests] --> PUSH[GitHub push / PR]
  PUSH --> CI[Actions: lint + headless tests]
  CI --> EXP[Godot headless Web export]
  EXP --> VER[大小 / hash / browser smoke]
  VER --> ART[GitHub artifact]
  ART -->|Owner 核對 digest 後親手發布| PREV[Vercel protected Preview]
  PREV --> OWN[Owner iPhone 測試]
  OWN --> REV[Independent review]
  REV -->|另一次 Owner 授權| REL[Release]
```

## 2. 避免重複部署
**v0.1 設計為「GitHub Actions 是唯一部署者」；R1 建議改為「Actions 只建置及驗證，Owner 親手發布」（ADR-010 修訂建議，待批）。** Vercel Git integration 只用作 project 與 repo 的關聯。四層防護：
1. `web/vercel.json`：`git.deploymentEnabled: false`（[官方設定](https://vercel.com/docs/project-configuration/git-configuration)）。
2. Vercel Project 的 Ignore Command 為 `exit 0`；官方語意是 exit 0 時略過 build。
3. Project 設定 `previewDeploymentsDisabled: true`。日後啟用 Preview 時須由 Owner 授權解除。
4. Phase 0 沒有任何會執行 `vercel deploy` 的 workflow。

v0.1 倚賴 Actions environment 人手批准；在 private repo 上不可用（§8）。改動第 1–3 項需要 Owner 授權。

## 3. Workflow 設計

| Job | 觸發 | 內容 |
|---|---|---|
| `verify` | PR、develop push | 靜態檢查、unit、integration、短 simulation |
| `simulate` | 人手或 release | 完整 simulation，matrix 分片 |
| `web-build` | develop、人手 | import、export、壓縮、manifest、大小 |
| `web-smoke` | web-build 後 | 真 Chromium 及 WebKit 開啟，console 無 error、載入至 READY、截圖 |
| `preview` | **不在 Actions** | Owner 在本機按 §8 發布；紀錄 URL、SHA、digest |
| `production` | **不存在** | 日後獨立授權 |

Playwright WebKit 不等於 iPhone Safari，只能找一般錯誤。

### 可重現性
- `toolchain.lock`：Godot 版本、commit、editor 及 export template 的 SHA-256；CI 與本機共同讀取。
- 下載後先核對 checksum；第三方 Actions 固定至 commit SHA。
- 使用 Linux headless：`--headless --import`，再 `--headless --export-release "Web"`；檢查 exit code **及** log 內錯誤，因匯出成功碼本身不足以證明產物完整。
- Cache key：Godot 版本＋資產 manifest hash。Cache 可以隨時刪除，不能是唯一素材來源。
- Runtime 素材由 Git、LFS 或授權 storage 還原，缺檔即失敗。
- `BuildInfo` 在 export 前產生：版本、run number、SHA、UTC 時間、platform、engine、quality、environment。

### Build identity
Settings → About 及 debug overlay 顯示：`0.1.0 (152) · a1b2c3d4e5f6 · 2027-01-10T08:00Z · Web · Godot 4.7.2 · Balanced · preview`（格式例子）。原生與 Web 使用同一 resource。

## 4. 成本
GitHub Free 每月包含 US$12 Actions 運算額（[官方](https://docs.github.com/en/billing/concepts/product-billing/github-actions)）。按現價：Linux 2-core US$0.006／分鐘 ≈ 2,000 分鐘；macOS US$0.062／分鐘 ≈ 193 分鐘。Artifact storage 500 MB、cache 每 repo 10 GB。

- 因此 iOS build 在本機做，不用 hosted macOS runner。
- 若每次 verify＋web-build 為 15 分鐘（ESTIMATE），每月約 133 次。
- 啟用前先確認 Actions budget 上限為 US$0，避免超額。
- Artifact 保留 7 日。

## 5. 固定測試入口
- 任何 Preview 均須另獲 Owner 授權。
- 每個 build 有獨立 Preview URL；另以 `playtest` alias 指向最近一個**已通過 smoke test** 的 build。
- Preview 受 Vercel Authentication 保護。Password Protection 在 Hobby 不可用；Owner 在 iPhone 以 Vercel 帳戶登入。
- 回滾：將 alias 指回上一個 `artifact_digest`；檔案不可變，不需重建。

## 6. 方案與條款風險
- Hobby 只限個人或**非商業**用途（[條款 §4](https://vercel.com/legal/terms)）。Owner 個人測試是否會因產品有商業目標而受影響，屬未定；公開商業試玩前應升級、改用其他 host 或取得確認。
- 同一條款訂明 Hobby 內容可被用於 AI 訓練及分享。Private repo 不應被整個上傳；只上傳核准的 build。首次部署前須由 Owner 決定 OD-07，並檢查帳戶有沒有 opt-out。

## 7. 目前 Vercel 狀態
見 `docs/evidence/PHASE-0-INFRASTRUCTURE.md`。

## 8. Private repo 下的審批
GitHub repo **永久 PRIVATE**，除非 Owner 日後明確另行決定。以下查閱 2026-12-22，來源：[Environments](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments)、[Protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)、[Rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets)。

| Private repo 功能 | Free | Pro | Team |
|---|---|---|---|
| Environment secrets | 否 | 是 | 是 |
| Environment **required reviewers**、wait timer | **否** | **否** | **否** |
| Deployment branch 限制 | 否 | 是 | 是 |
| Branch protection／rulesets | 否 | 是 | 是 |
| PR required reviewers（經 branch protection） | 否 | 是 | 是 |

本 repo 實測：branch protection 與 rulesets API 均為 403，environment 數為 0。因此 v0.1 的「Environment 人手批准」在 private repo **三個方案都不可行**；升級 Pro 只能解決 branch protection 及 secrets。

**另一個限制：** Agent 目前使用的 GitHub CLI 與 Owner 是同一帳戶，`github.actor` 或 PR approval 不能分辨兩者。所以平台按鈕本身不能證明是 Owner 批准。

### 建議流程（待 OD-18）
1. Actions 或本機只建置、測試、產生 artifact＋manifest；**GitHub 不存任何部署 token**。
2. Agent 提交請求：SHA、`artifact_digest`、測試結果、範圍、到期時間。
3. Owner 核對後，在 `state/decisions.md` 記錄批准該 digest，一次有效。
4. Owner 親手在自己終端發布已建好的產物；發布前重算 digest。Agent 不執行。
5. 發布後讀回 URL、digest、保護狀態及 deployment 數，寫入 evidence。

殘餘限制：本機現有 Vercel CLI 已登入，技術上 agent 仍可呼叫；目前靠 AGENTS 規則約束。若 Owner 要技術隔離，可登出該 CLI，或使用另一個只由 Owner 持有的帳戶。

替代方案：Pro 加 environment secrets，可減少 secret 外洩但仍沒有 required reviewers；GitHub Enterprise 的完整功能對本項目不成比例。任何升級都是付費決定，未批准。

### 現行做法（Amendment 002，取代上面第 2–4 步）
Owner 已授權 agent 部署非公開 preview。唯一途徑是 `tools/preview.py --deploy`：人手執行，只接受由已提交 commit 建置的產物，只用 `preview` target；上載前核對 Vercel Authentication 已開，上載後以未登入身分讀三個路徑，任何一個回 200 即移除該部署並失敗。Git 自動部署維持關閉（§2 第 1、2 項）；§2 第 3 項 `previewDeploymentsDisabled` 若阻擋上載，按此授權解除。Repo 內不存 token。Production 仍未授權。

**現況（2026-12-22 16:3x）：已部署一次 Production target**（commit `ae9a54c`，digest `281d65bffc5c8811`），因 Owner 要求試玩連結，而 Vercel 規定首次部署必為 Production。讀回：兩個帳戶網址未登入回 302；自動配發的 `street-kings-blond.vercel.app` 未登入回 200，即公開。原因是 `all_except_custom_domains` 不涵蓋正式網域。工具當時顯示已移除，但其實沒有成功；已改正。Owner 其後批准移除該網域，讀回 404；其餘網址未登入回 302。見 KI-19。

### GitHub Pages（Owner 2026-12-22 批准）
公開試玩只經 `.github/workflows/pages.yml`：人手啟動並指定 release tag，下載該 release 的 `StreetKings-web.zip`，核對 SHA-256 後發布；不建置、不存 secret。網址 <https://penny323mo.github.io/street-kings/>，任何人可開啟。Pages 不能設定自訂 header，所以 `no-store` 靠頁面自行要求，並以 meta 標明不收錄。Vercel 原本須登入，Owner 其後於同日指示取消，現為公開；兩者都不會因 push 而自動部署。

## 9. P1 同網絡真機測試（只有設計）
1. 使用系統已有 Python／OpenSSL，或屆時獲批工具；server 只綁定 Mac 的區域網絡 IP，根目錄只限 Web build，不可是 repo。
2. 臨時憑證有效期 ≤ 7 日；iPhone 須由 Owner 親手信任，測完移除憑證描述檔。Private key 不入 Git。
3. 路徑帶隨機字串；不開 router port、不用公開 tunnel。
4. 每次測試前核對 digest；完結後停止 server、確認 port 已關、刪除臨時 key。
5. 記錄開始、結束、裝置、iOS 版本、digest。

iOS 對自簽憑證、audio 及 storage 的行為是否與正式網域相同，屬 REQUIRES PROTOTYPE。此方法只適用於 Owner 與 Mac 同一網絡；遠端試玩仍要等另一次授權。

## 10. 安全
部署 token 及 Apple 簽署資料不進 repo、Actions secrets 或 log；簽署資料留在 macOS Keychain。若日後 OD-18 選擇把 secret 放 GitHub，須先完成新的 threat review。PR from fork 不可取得 secrets。
