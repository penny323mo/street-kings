# 21 — 備份與復原

版本 0.2（R1 修訂，PROPOSED）｜2026-12-22

## 1. 現況
| 資料 | 第二副本 | 異地副本 | 狀態 |
|---|---|---|---|
| 已 push 的文件 | GitHub | GitHub | 有 |
| 未 push 工作 | 無 | 無 | 風險 |
| `source-assets/`、`evidence/` | **無** | **無** | 目前為空；一旦有檔案便是缺口 |

Time Machine 與專案同在一隻實體 SSD，且專案已被排除；**不計作備份**。同一 SSD 的另一個資料夾也不計。

## 2. 目標
| 類別 | RPO（最多損失） | RTO（恢復時間） |
|---|---|---|
| 程式、文件 | 一個 session | 2 小時 |
| 正式 source assets | 24 小時（有改動時） | 1 天 |
| Evidence | 一個 milestone | 3 天 |
| Build | 不備份，由 SHA 重建 | — |

## 3. 建議（OD-08，未批准支出）
1. **首選：** 另一隻實體外置磁碟，每週或每次素材 session 後人手同步，平時離線存放。
2. **加強：** 另加一份加密雲端備份，供火災、失竊及 SSD 故障使用。
3. 即使 T00 已完成，任何 session 發現備份碟不可用時，只接受可重新取得、或 ≤ A′ 上限而已入 Git 的素材。

### 統一期限

| 類 | 內容 | 決定期限 | 完成期限 | 未完成時 |
|---|---|---|---|---|
| **A 另一實體磁碟** | 不同實體裝置；同一 SSD 的 volume 或資料夾不算 | OD-08，P1 批准前 | **P1-T00 出口**，並已成功還原一次 | T00 不可完成 |
| **B 加密異地備份** | 離開住處的加密副本；GitHub 只算文字及程式的異地副本 | P4 批准前 | 首個 P4 正式素材前 | P4 不可開始製作 |
| **Interlock** | AssetRecord 標 `reobtainable=false` 時，必須有 A 的備份位置及 checksum | — | 隨時 | 拒絕進入 `source-assets/` |

A 與 B 不能互相取代。v0.1 REQ-SAVE-005 寫「另一實體**或**加密異地」，現建議收緊為兩者在不同期限均須完成（CR-009）。

## 4. 完整重建程序（換 Mac 或 SSD）
1. 新磁碟建立預定目錄，由 Owner 核准新 UUID。
2. 由 GitHub clone 至 `repo/`；核對 tag 及 HEAD。
3. 按 `docs/03` 及 ADR 安裝固定版本的 Godot、templates、Blender、Xcode。
4. 由獨立備份還原 `source-assets/`；按 manifest 比對 SHA-256。
5. 重新匯入 `.godot/`；執行全部 headless 測試。
6. 匯出一個 Web 及一個 iOS build，與上一個已接受版本比較。
7. Apple 簽署由帳戶重新產生；不由 repo 還原。
8. 將結果記錄到 `docs/evidence/`。

P1 出口前，須以另一個臨時目錄完成第 2–5 步一次。未測試過的備份只可標為 UNVERIFIED。

## 5. 事故處理
- SSD 不見：不寫入；不建立假 `/Volumes/Ext`；工作標為 BLOCKED。
- Git 損毀：保留原目錄作唯讀，另行 clone；人手取回未提交檔案。
- GitHub 帳戶失效：本機 repo 加定期 `git bundle` 到獨立備份。
- 錯誤刪除：先查 Git、備份、廢紙簍；不要立即向同一卷宗寫大量資料。
