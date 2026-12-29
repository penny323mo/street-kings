# AGENTS.md — 所有 Agent 的共同規則

**現行框架：Amendment 002 自主連續執行，加 [Amendment 003 定期匯報](docs/governance/AMENDMENT-003-PROGRESS-REPORTING.md)（只供參考，不等回覆），[Amendment 004 街頭足球與自由模式](docs/governance/AMENDMENT-004-STREET-FOOTBALL.md)，[Amendment 005 共用主機資源規則](docs/governance/AMENDMENT-005-SHARED-MAC.md)，以及 [Amendment 006 V1.0 目標](docs/governance/AMENDMENT-006-V1-GOAL.md)。** 授權、限制、OD 決議見 [docs/governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md](docs/governance/AMENDMENT-002-AUTONOMOUS-EXECUTION.md)；與其他文件衝突時以它為準。

## 開工
1. 核對 `/Volumes/Ext` 的 Volume UUID 是 `360D7A4A-C608-4682-83A6-F846453A166D`（`tools/storage_check.sh`），不符即停止寫入，不可自建假目錄。
2. 讀 `state/session-handoff.md`，然後 `state/current.md`、`next-actions.md`、`known-issues.md`。直接由「下一個可執行動作」繼續，不要求 Owner 重述或再次批准。
3. `git fetch` 並核對 HEAD；工作樹有未知修改先查明來源。

## 執行
- 每項工作：需求／spec → 邊界與驗收 → 測試 → 實作 → 實際執行及觀察 → 回歸 → 更新 state → commit／push → 下一項。文件服務於遊戲，不可代替遊戲。
- **直接開發、驗證、push（Owner 指令，2026-12-28）：** 細改動只跑 `tools/gdcheck.sh` 和直接有關的測試，過了就 commit、push `main`。不為每個細改動做試裝、觸控試玩或開 CI（`pages.yml`）。儲齊一批才一次過試裝、試玩、上線。沒有跑的要寫明；不刪測試，不放寬標準。
- 日常技術決定自行處理；重要者寫 ADR。同一方法失敗兩次須換方法或補證據。
- Phase 完成後自動進入下一個 Phase。只有 Amendment 002 §5 的情況才找 Owner。

## 主機資源（Owner 指令，2026-12-25 起，所有 Agent 及 subprocess）
- 本機同時運行其他有時限的 Production Runtime。本項目所有 Godot 指令（`--check-only`、`--headless`、測試、模擬、場景驗證、匯入、效能）必須經 `taskpolicy -b nice -n 19`。
- **全項目合計最多同時 4 個 Godot 進程**，不是每個 Agent 各 4 個。不得以拆分 worker、subagent 或 shell 繞過。有資源壓力時降至 1–2 個。
- `tools/gate_install.sh` 把以上規則裝在 Godot 前面，自動排隊；開工先執行 `tools/gate_install.sh --check`。不得直接執行 `real/` 內的 Godot。
- **2026-12-26 至 28，每日澳門時間 15:00 至翌日 06:00：** 禁止大型批量模擬、大型並行回歸、重型效能壓測、大量 Playwright session（只可一次一個）。程式、SPEC、review、輕量單元測試、美術、文件照常。
- **自動化測試必須靜音（Owner 指令，2026-12-27，所有 session、Agent、subagent）：** Godot 只經閘執行，閘自動加 `--audio-driver Dummy`；Chrome／Chromium 必須有 `--mute-audio`；Playwright（尤其 WebKit）只可經 `tests/silent.cjs` 載入，repo 以外的臨時 script 一樣。要聽聲音，只分析輸出的檔案，不播放。不改部機的音量；玩家的正式版照常有聲。`tests/gate.py` 會檢查。
- 不得停止或干擾其他項目的進程。閘內量度的速度（ms、fps）屬低優先次序下的數值，不可當作效能結果。

## 永遠不可
- Force push、改寫 `main` 歷史、更改 repo 可見度（2026-12-22 起由 Owner 設為 PUBLIC，所有推送即時公開）、公開發行、付費、提交秘密或簽署資料。
- 刪測試、放寬驗收標準來換取 PASS；捏造測試、截圖、真人、真機或獨立審核證據。
- 把 TARGET／ESTIMATE／SIMULATED 寫成真機或真人結果；把作者自檢寫成獨立審核。
- 觸及 `/Volumes/Ext` 內其他 Project，或作不必要的系統全域更改；建立 daemon、cron、LaunchAgent。

## 收工
測試 → 秘密及大檔檢查 → 更新 `state/`（特別是 `session-handoff.md`）→ commit → push → 讀回遠端 HEAD。未能推送標記 `PUSH_PENDING`。

## 慣例
- 文件用繁體中文，技術名詞保留英文；程式識別字用英文。
- 工具在 `/Volumes/Ext/GameProjects/StreetKings/tools/`，版本見 `toolchain.lock`。大型素材在 `../source-assets/`，產物在 `../builds/`。
- 測試指令見 `tests/README.md`。所有檢查程式失敗必須 exit 非 0。
