# 17 — Git Workflow

> **2026-12-22 更新：** Owner 已發出 [Amendment 002](governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)，授權 Phase 0–7 連續自主執行。本文內「待批准」「PENDING」「NOT AUTHORIZED」及 Owner 逐階段批准的條文為歷史紀錄，以 Amendment 002 為準。

版本 0.2（R1 修訂，PROPOSED）｜2026-12-22

## 1. 分支

| 分支 | 用途 | 合併條件 |
|---|---|---|
| `main` | Owner 已接受的基線；首次 Phase 0 規劃可直接建立 | Owner 接受；之後不直接 commit |
| `develop` | P1 獲批後建立，整合分支 | 自動測試＋自檢 |
| `feature/<REQ 或 TASK>-<slug>` | 單一任務 | PR 至 develop |
| `fix/<issue>-<slug>` | 修正 | 附重現測試 |
| `experiment/<slug>` | 技術驗證 | **不直接合併**；結論寫入 ADR |
| `release/<version>` | 候選版 | 凍結功能 |

Phase 0 審核期間的修正：開 `docs/phase0-rN` 分支並以 PR 供審核，Owner 批准後才進 `main`。

Repo **永久保持 PRIVATE**，除非 Owner 日後明確另行決定；不可為取得免費功能而轉為 public。已核實：本 repo 的 branch protection 及 rulesets API 均回應 403「Upgrade to GitHub Pro or make this repository public」，所以目前沒有技術性保護，只有流程約束。方案比較見 `20` §8。

## 2. Commit
格式：`<type>(<area>): <摘要>`，正文列 `Refs: REQ-..., TASK-...`。一個 commit 一個意圖。生成式 agent 附上工具所要求的署名行。作者 email 在本 repo 使用 GitHub noreply，不暴露私人地址；只設 repo-local config，不改全域。

## 3. Session 完成程序
1. `git status --short`
2. `git diff` 與 `git diff --staged`
3. 核對修改只在獲授權範圍
4. 執行相關測試並記錄輸出
5. 更新 spec 狀態及 `state/`
6. 掃描秘密及 > 10 MB 檔案
7. 明確加入檔案後 commit
8. push 至適當 branch
9. `git fetch` 後以 `git ls-remote origin <branch>` 讀回
10. 核對 `HEAD` 與遠端 SHA 相同、working tree clean

| 狀態 | 意義 |
|---|---|
| `SYNCED` | 第 9–10 步有證據 |
| `PUSH_PENDING` | 已 commit，未 push |
| `LOCAL_ONLY` | 未 commit 或只存在本機 |

不得把 `LOCAL_ONLY`／`PUSH_PENDING` 說成已備份。

## 4. 回滾
- 已推送：`git revert`，保留歷史。
- Baseline 以 annotated tag：`phase0-submitted-v0.1`（提交）、`phase0-approved-vX.Y`（只在 Owner 批准後）。
- Save schema 或 asset 格式改變前，先建立 tag 並記錄資料回滾方法。
- 禁止 force push、刪除遠端分支歷史、`reset --hard` 他人的未提交工作。

## 5. 秘密
提交前搜尋常見 token 前綴、private key 標頭、`.env`、憑證副檔名。若秘密曾被 push：立即停止、通知 Owner 撤銷該秘密，不可只刪檔了事。

## 6. PR 檢查表
需求 ID、範圍、測試結果、真機／視覺證據、效能影響、授權影響、文件更新、已知問題、回滾方法。

## 7. 同步方式
只用正常 Git 指令。不裝 daemon、cron、自動 push hook 或背景 agent。
