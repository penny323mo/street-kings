# 16 — 儲存架構

版本 0.1｜核對時間 2026-12-22 06:5x CST

## 1. 已核對事實（VERIFIED FACT）
方法：`diskutil info`、`diskutil list`、`mount`、`df`、`tmutil destinationinfo`、`tmutil isexcluded`。

| 項目 | 結果 |
|---|---|
| Volume Name／掛載 | `Ext`／`/Volumes/Ext`（`/dev/disk7s1`） |
| Volume UUID | `360D7A4A-C608-4682-83A6-F846453A166D` |
| 裝置 | External、USB、Solid State；媒體名稱 `N3500CN 2TB`；實體 `disk6`，APFS container `disk7`（physical store `disk6s2`） |
| File system | APFS，未加密；mount 選項 `noowners` |
| 讀寫 | Read-write，專案目錄可寫 |
| 容量 | 容器 2.05 TB；可用約 879 GB |
| Time Machine | `Ext` **不是**備份卷宗；但同一 container 內另有 `TimeMachine` 卷宗（`disk7s2`），是目前的本機備份目的地 |
| 專案是否受 Time Machine 備份 | **否**，`tmutil` 顯示 Excluded |
| 內置磁碟 | 251 GB；根卷宗可用約 64 GiB |

## 2. 重要風險
**Time Machine 目的地與本專案在同一隻實體 SSD。** 這隻 SSD 損壞、遺失或被加密勒索時，專案與 Time Machine 會一同失去；而且本專案目前根本沒有納入 Time Machine。目前唯一異地副本是 GitHub private repo，只包含文字和已提交內容。獨立備份方案見 `21`，需要 OD-08。

`noowners` 代表檔案擁有權不受強制，因此秘密檔案不應依賴此磁碟的權限保護；簽署憑證留在 macOS Keychain。

## 3. 目錄責任
根：`/Volumes/Ext/GameProjects/StreetKings/`

| 路徑 | 內容 | Git | 可重建 |
|---|---|---|---|
| `repo/` | 唯一 Git repository | 是 | 由 GitHub |
| `source-assets/` | Blender、原始下載、mocap、錄音 | 否，只登記 manifest | **否：必須另作備份** |
| `builds/<platform>/<version>-<sha>/` | 匯出產物 | 否 | 是 |
| `exports/` | Xcode project 等中間產物 | 否 | 是 |
| `evidence/` | 影片、trace、報告 | 只存索引 | **否** |
| `benchmarks/` | 效能原始資料 | 只存摘要 | 否 |
| `archive/` | 淘汰但需保留的檔案 | 否 | 視情況 |

Session 開始前所有指定目錄已存在且為空；本次沒有刪除或移動任何既有檔案。

## 4. Storage Health Check（設計）
每個 session 在第一次寫入前執行。任何一項 FAIL 即停止寫入。

| 次序 | 檢查 | PASS |
|---:|---|---|
| 1 | `/Volumes/Ext` 是 mount point，而不是普通資料夾 | `mount` 有對應項目 |
| 2 | `diskutil info -plist` 的 `VolumeUUID` | 等於 §1 的值 |
| 3 | 裝置為 External | 是 |
| 4 | File system APFS、可寫 | 是 |
| 5 | 可用空間 | ≥ 50 GB；< 150 GB 警告 |
| 6 | `git rev-parse --show-toplevel` | 等於預定 repo 路徑 |
| 7 | `origin` | `penny323mo/street-kings` |
| 8 | 內置碟可用空間 | ≥ 25 GB，否則警告 |

P1 會以 `tools/storage-check` 實作：只讀、不 `mkdir /Volumes/Ext`、不修理、不卸載，失敗時回傳非零碼。

最低人手命令：

```sh
diskutil info /Volumes/Ext | grep -E 'Mounted|Volume UUID|Device Location|Read-Only'
git -C /Volumes/Ext/GameProjects/StreetKings/repo rev-parse --show-toplevel
```

若 UUID 因更換 SSD 而合理改變：Owner 確認後更新本文件、`AGENTS.md` 及 `state/decisions.md`。

## 5. 減少使用內置 SSD
不更改全域設定的做法：
- Build 時以參數指定輸出路徑；Xcode 使用 `-derivedDataPath` 指到 `exports/xcode-derived/`。
- Blender、render、mocap 暫存放 `source-assets/` 或 `evidence/` 內的 `tmp/`。
- Godot editor 可評估 self-contained 模式（在 editor 旁放 `._sc_`），令設定與 templates 留在外置碟；P1-T00 須驗證其效果，標記 REQUIRES PROTOTYPE。
- Xcode 本體及 iOS platform 會使用內置空間，安裝前先看 Apple 所列大小；若剩餘空間會低於 25 GB 則先交 Owner 決定。

## 6. 拔線風險
開發期間 SSD 拔出可能令 Git index、scene 或 Blender 檔損毀。收工前 commit／push；不在 Git 操作或匯出期間拔線；重新接上後先做 §4 及 `git fsck`。
