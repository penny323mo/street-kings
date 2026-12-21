# AGENTS.md — 所有 Agent 的共同規則

## 開工前必做
1. 執行儲存核對（`docs/16-STORAGE-ARCHITECTURE.md` §4）。Volume UUID 必須是 `360D7A4A-C608-4682-83A6-F846453A166D`，不符即停止寫入。
2. 讀 `state/current.md`、`state/next-actions.md`、`state/known-issues.md`、`state/decisions.md`。
3. `git fetch` 後比對本地與遠端 HEAD；工作樹有未知修改時，先查明來源，不得覆蓋。
4. 只讀今次任務需要的 spec，不必載入全部文件。
5. 說明今次使用的模型、工具版本與上次紀錄有何不同。

## 授權邊界
- `state/current.md` 寫明的授權階段是唯一依據。目前只有 Phase 0；**不得**建立 `project.godot`、寫遊戲程式、下載素材或部署。
- Phase 只可由 Owner 明確批准後進入。Agent 或 Reviewer 的 PASS 不等於 Owner 批准。

## 永遠不可
- Force push、改寫 `main` 歷史、將 repo 改為 Public、提交秘密或簽署資料。
- 刪測試、放寬驗收標準、改寫需求來換取 PASS。需要更改時走 `docs/13-MASTER-IMPLEMENTATION-PLAN.md` §3 Change Control。
- 把 TARGET／ESTIMATE 寫成實測結果。
- 靜默降級模型、技術方案、素材品質或驗收標準。
- 觸及 `/Volumes/Ext` 內其他 Project，或更改 macOS／Xcode／Godot 全域設定。

## 收工前必做
依 `docs/17-GIT-WORKFLOW.md` §3：status → diff → 範圍核對 → 測試 → 更新 `state/` → 秘密及大檔檢查 → commit → push → 讀回遠端 HEAD。未能推送就標記 `PUSH_PENDING`。

## 慣例
- 文件以繁體中文書寫，技術名詞保留英文；程式識別字用英文。
- 重要陳述使用狀態標籤：VERIFIED FACT、OWNER CONFIRMED、PROPOSED DESIGN、TECHNICAL ASSUMPTION、ESTIMATE、REQUIRES PROTOTYPE、UNVERIFIED、BLOCKED。
