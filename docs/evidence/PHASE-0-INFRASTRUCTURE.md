# Phase 0 — Infrastructure Evidence

核對日期：2026-12-22（CST）。以下是執行者讀回結果，**尚未經獨立審核**。

## A. External SSD
| 檢查 | 結果 | 方法 |
|---|---|---|
| Volume／mount | `Ext`／`/Volumes/Ext`，真實 mount point | `diskutil info`、`mount` |
| UUID | `360D7A4A-C608-4682-83A6-F846453A166D` | `diskutil info` |
| External | PASS：USB、external physical `disk6` → APFS container `disk7` → `disk7s1` | `diskutil list` |
| File system、讀寫 | APFS，read-write，專案目錄可寫 | `diskutil info`、`test -w` |
| 容量 | 容器 2.05 TB，可用約 879 GB | `diskutil info` |
| Time Machine | `Ext` 不是備份卷宗；同一 SSD 的 `TimeMachine` 才是 | `tmutil destinationinfo` |
| Project | `/Volumes/Ext/GameProjects/StreetKings/` | |
| Repository | `/Volumes/Ext/GameProjects/StreetKings/repo/` | `git rev-parse` |

專案資料夾在 session 開始前已存在而且是空的，直接沿用；沒有修改 `Ext` 內其他目錄。

## B. GitHub
| 檢查 | 結果 |
|---|---|
| CLI 身份 | `penny323mo` |
| 建立前同名檢查 | 不存在 |
| URL | https://github.com/penny323mo/street-kings |
| Visibility／default branch | PRIVATE／`main` |
| 首次 commit | `0711e148987784ee82c0e560711353420074afd4`，local 與 remote 一致 |
| Force push | 沒有 |
| Git LFS | 未安裝、未啟用 |

最新 HEAD 不可能寫在自己的 commit 內，請用：`git rev-parse HEAD` 對比 `git ls-remote origin main`。

## C. Vercel
以 API 讀回：

| 檢查 | 結果 |
|---|---|
| Team／plan | `penny323s-projects`／Hobby |
| Project | `street-kings`（`prj_Oooupz9waN67T51ZfrY0GITa6UJA`） |
| Dashboard | https://vercel.com/penny323s-projects/street-kings |
| Git link | GitHub `penny323mo/street-kings`；production branch `main` |
| Framework／root／output | Other（`null`）／`web`／`public` |
| 自動部署 | 停用：`web/vercel.json` `git.deploymentEnabled=false`、Ignore Command `exit 0`、`previewDeploymentsDisabled=true` |
| Protection | Vercel Authentication：`all_except_custom_domains`（Standard）；Git fork protection 開啟；Password protection 不適用於 Hobby |
| Deploy hooks | 0 |
| 連結後 deployment 數 | **0** |
| 連結後首次 push 的 deployment 數 | **0**（見 D） |

執行紀錄：先建立空 project，再關閉部署並讀回，最後才連接 Git。設定過程曾短暫把 protection 設為較弱的 `legacy-standard`，讀回時發現並改回 Standard；當時沒有連接 repo，也沒有任何 deployment。

## D. 連結後 push 測試
連結後推送 commit `cbe4ef1f3453ce49e156a10aa3a932e9c35f1dee`，於約 36 秒內三次讀取 Vercel deployments API，均為 0；GitHub deployments、commit statuses、check runs 亦為 0。這證明該次 push 沒有觸發部署；日後每次改動 Vercel 設定後都要重測。

## E. 範圍核對
- 沒有 `project.godot`、GDScript、scene、shader 或正式素材。
- 沒有 GitHub workflow、deploy hook、購買或安裝。
- 物理驗算在 session 暫存區進行，沒有納入 repo。
