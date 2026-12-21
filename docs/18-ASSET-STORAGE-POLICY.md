# 18 — Asset Storage Policy

版本 0.1｜2026-12-22

## 1. 目前事實
- Git LFS **未安裝**，亦未啟用；repo 內沒有 LFS 物件。
- GitHub Free 每月含 10 GiB LFS storage 及 10 GiB bandwidth；超額為 storage US$0.07、bandwidth US$0.0875／GiB（單價來自搜尋摘要，額度直接讀自[官方文件](https://docs.github.com/en/billing/concepts/product-billing/git-lfs)）。Budget 為 US$0 時超額即停用；**budget 被刪除且有付款方法時沒有上限**。
- 啟用前 Owner 應在 Billing 頁確認 LFS budget 為 US$0。

## 2. 分類

| 類 | 存放 | 規則 |
|---|---|---|
| A 一般 Git | 程式、`.tscn/.tres`、shader、文件、測試、manifest、`.uid`、`.import` | 必須提交 |
| A′ 細小 binary | 已核准 runtime PNG/WebP/OGG/GLB，單檔 ≤ 1 MB 且少改 | 可入 Git；A′ 總量 ≤ 150 MB |
| B LFS 候選 | 1–100 MB、runtime 必需、會改版 | 獲批後才以 `.gitattributes` 逐類啟用 |
| C 外置＋獨立備份 | Blend 原檔、mocap raw、PSD、EXR、WAV master、影片、付費包原檔 | 不入 Git；manifest＋備份 |
| D 永不提交 | cache、秘密、憑證、build、log | `.gitignore` 加提交前掃描 |

## 3. 決策流程
1. 授權是否准許存於 GitHub？否 → C。
2. Runtime 是否需要？否 → C。
3. ≤ 1 MB 而少改？是 → A′。
4. 改版頻率 × 大小會否令 12 個月 LFS 儲存 > 7 GiB？會 → 重新考慮 C 或 Releases／其他 storage。
5. 其餘 → B。

LFS 每一版本都佔 storage；每次 CI checkout 也用 bandwidth。以 1 GiB runtime 素材計，沒有 cache 時每月約 10 次完整 checkout 就用盡免費 bandwidth，因此 CI 必須使用 cache。

## 4. 啟用 LFS 的觸發點
P1 結束時，若 A′ > 150 MB 或出現 > 1 MB 而常改的 runtime 素材，就提出 OD-09。Phase 0 及 P1 初期不需要 LFS。GitHub 會拒絕 > 100 MB 的普通檔案，因此提交前以 10 MB 作本地警戒線。

## 5. Runtime 可恢復要求
所有 `runtime_dependency=true` 的素材，必須能由以下其中一項還原：Git／LFS、獨立備份、或固定網址＋checksum（只作最後方法，因網站可能消失）。每個 Phase gate 做一次抽樣還原；P4 起做一次全新目錄完整還原。

Manifest 格式見 `10-ASSET-REGISTRY.md` §7。
