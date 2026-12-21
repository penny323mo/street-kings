# 20 — CI/CD 與 Vercel

版本 0.1｜2026-12-22。**只有設計。** 沒有 workflow、deploy hook 或部署。

## 1. 流程

```mermaid
flowchart LR
  DEV[外置 SSD 開發] --> SPEC[Spec / tests] --> PUSH[GitHub push / PR]
  PUSH --> CI[Actions: lint + headless tests]
  CI --> EXP[Godot headless Web export]
  EXP --> VER[大小 / hash / browser smoke]
  VER --> ART[GitHub artifact]
  ART -->|人手批准 environment| PREV[Vercel protected Preview]
  PREV --> OWN[Owner iPhone 測試]
  OWN --> REV[Independent review]
  REV -->|另一次 Owner 授權| REL[Release]
```

## 2. 避免重複部署
**GitHub Actions 是唯一部署者。** Vercel Git integration 只用作 project 與 repo 的關聯。四層防護：
1. `web/vercel.json`：`git.deploymentEnabled: false`（[官方設定](https://vercel.com/docs/project-configuration/git-configuration)）。
2. Vercel Project 的 Ignore Command 為 `exit 0`；官方語意是 exit 0 時略過 build。
3. Project 設定 `previewDeploymentsDisabled: true`。日後啟用 Preview 時須由 Owner 授權解除。
4. Phase 0 沒有任何會執行 `vercel deploy` 的 workflow。

日後 CI 使用 prebuilt 或直接上載 `web/public`，並以 Actions environment 人手批准。改動第 1–3 項需要 Owner 授權。

## 3. Workflow 設計

| Job | 觸發 | 內容 |
|---|---|---|
| `verify` | PR、develop push | 靜態檢查、unit、integration、短 simulation |
| `simulate` | 人手或 release | 完整 simulation，matrix 分片 |
| `web-build` | develop、人手 | import、export、壓縮、manifest、大小 |
| `web-smoke` | web-build 後 | 真 Chromium 及 WebKit 開啟，console 無 error、載入至 READY、截圖 |
| `preview` | 人手批准 | Vercel Preview；寫回 URL、SHA |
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
- 每個 build 有獨立 Preview URL；另以 `playtest` alias 指向最近一個**已通過 smoke test** 的 build。
- Preview 受 Vercel Authentication 保護。Password Protection 在 Hobby 不可用；Owner 在 iPhone 以 Vercel 帳戶登入。
- 回滾：將 alias 指回上一個 SHA；檔案不可變，不需重建。

## 6. 方案與條款風險
- Hobby 只限個人或**非商業**用途（[條款 §4](https://vercel.com/legal/terms)）。Owner 個人測試是否會因產品有商業目標而受影響，屬未定；公開商業試玩前應升級、改用其他 host 或取得確認。
- 同一條款訂明 Hobby 內容可被用於 AI 訓練及分享。Private repo 不應被整個上傳；只上傳核准的 build。首次部署前須由 Owner 決定 OD-07，並檢查帳戶有沒有 opt-out。

## 7. 目前 Vercel 狀態
見 `docs/evidence/PHASE-0-INFRASTRUCTURE.md`。

## 8. 安全
Vercel token 及任何 Apple 簽署資料只存於 GitHub Environment secrets，最小權限；PR from fork 不可取得 secrets。Log 不列印環境變數。
