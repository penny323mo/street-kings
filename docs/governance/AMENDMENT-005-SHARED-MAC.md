# AMENDMENT-005 — 共用 Mac mini 資源規則

**狀態：現行。來源：Owner 指令，2026-12-25（約 16:26）。立即生效。**

## 1. Owner 原文

> 本機同時運行其他具有時限要求的 Production Runtime。StreetKings 必須降低資源競爭，不得因大型批量測試影響其他項目。
>
> **RESOURCE LIMITS** 所有 Godot 指令，包括：--check-only、--headless、自動化測試、批量模擬、場景驗證、資產匯入、效能測試，必須使用：`taskpolicy -b nice -n 19`
>
> 全項目最多同時運行 4 個 Godot 進程。此限制包括所有 subprocess、Agent 及並行測試工具。不是每個 Agent 各 4 個。不得透過分拆 worker、subagent 或 shell 繞過限制。
>
> **PEAK-HOUR PROTECTION** 2026-12-26 至 2026-12-28，每日澳門時間 15:00 至翌日 06:00：禁止大型批量模擬。禁止大型並行回歸。禁止重型效能壓測。禁止大量 Playwright session。可以繼續：程式開發、SPEC 及 SDD、Code review、輕量單元測試、美術及場景設計、文件及證據整理。不需要停止整個項目。
>
> **ENFORCEMENT** 核對現有本項目進程。安全完成或停止超額工作。不得停止其他項目的進程。如出現資源壓力，主動降低至 1 至 2 個並行進程。不得為追求開發速度犧牲主機整體穩定性。將上述規則寫入項目 AGENTS.md 及相應的測試啟動工具。不新增常駐 daemon 或 cron。提交一次合規報告，之後繼續原有開發工作。

## 2. 需求及驗收

| 編號 | 需求 | 如何執行 | 測試 |
|---|---|---|---|
| RES-01 | 每個 Godot 都用 `taskpolicy -b nice -n 19` | `tools/godot_gate.py` 裝在 Godot 程式的位置，誰啟動都經過它 | `tests/gate.py`：量度到 nice 19、優先次序 ≤ 4 |
| RES-02 | 全項目合計 ≤ 4 個 | 四個檔案鎖，程式結束（包括被強制終止）時由系統交還；其餘排隊 | 9 個同時啟動，最多 4 個在內；終止後位置交還 |
| RES-03 | 有壓力時降至 1–2 個 | 1 分鐘平均負載高於核心數 → 2 個；高於兩倍或記憶體有壓力 → 1 個。只限制新啟動的，不會中斷執行中的 | 六組數值 |
| RES-04 | 保護時段 2026-12-26 至 28，每日 15:00–翌日 06:00 | 大型模擬及量度的腳本，以及要求多於 20 場／回合的任何腳本，拒絕執行（exit 75）；`tests/all.sh` 拒絕執行；其他最多 2 個，每個最多用 10 分鐘 CPU 時間 | 14 個時間點，包括 14:59:59、15:00、05:59:59、06:00 |
| RES-05 | 不可繞過 | 項目內所有工具的並行數上限改為 4；`tests/all.sh` 開始前核對閘已安裝而且版本相同 | 掃描 `tools/`、`tests/` 全部腳本 |
| RES-06 | 不新增 daemon 或 cron | 閘只在啟動 Godot 時執行，然後變成 Godot 本身；沒有常駐程式 | 啟動的進程與 Godot 是同一個 PID |

最後一個保護時段在 **2026-12-29 06:00** 完結。Owner 的「每日 15:00 至翌日 06:00」按 26、27、28 日各開始一次解讀。

## 3. 界線

- 閘只管本項目 `../tools/godot/` 內的 Godot，不影響其他項目。原程式沒有修改，連同整個 app 搬到旁邊的 `real/`，簽署仍然有效；還原：`tools/gate_install.sh --remove`。
- Playwright 沒有自動閘：規則在 `AGENTS.md`，保護時段內一次一個，由執行的 Agent 遵守。
- 測試的「卡死」時限因為要計入排隊及低優先次序而加長；**驗收標準沒有改動**。
- 低優先次序會令 ms／fps 數值變差，不可與之前的數值比較。

## 4. 執行紀錄

- 指令前本項目超出限制：完整測試一次開最多 14 項，加上兩個 Agent，當時平均負載曾達 45（12 核心）。
- 指令後：停止了一個同時開 6 個 Godot 的編譯檢查（只讀檔案，沒有損失）；其餘執行中的改為 nice 19 完成。沒有觸及其他項目的進程。
- 第一次安裝時把程式在 app 內改名，macOS 因簽署不符而終止它；`tools/gdcheck.sh` 把「沒有輸出」當成 PASS，所以那一次編譯檢查的 PASS 無效。即時改正：原 app 保持不變，`gdcheck.sh` 及 `gate_install.sh --check` 都要先得到 Godot 的版本回覆。之後重新做的檢查才算數。

## 5. 合規核對（2026-12-25 16:40，AUTOMATED_VERIFIED，只限這部 Mac）

| 項目 | 結果 |
|---|---|
| `tests/gate.py` | 55 項，0 失敗 |
| 真正的 Godot 經閘執行（`gdcheck.sh`，每 0.5 秒點算） | 最多同時 4 個；測試中的 Godot 全部 nice 19 或以上、背景優先次序；93 秒，PASS |
| 完整測試、兩個分支、模擬代理同時工作 | 合計 4 個，其餘排隊 |
| 平均負載（1 分鐘） | 指令前最高約 45；16:40 為 6.7（12 核心） |
| 其他項目的進程 | 沒有停止或改動；核對時沒有見到其他項目的 Godot |

未能自動保證的：Playwright 數目及非 Godot 工具（例如 Blender、Python 素材程式）只靠 `AGENTS.md` 的規則。閘不會中斷已經開始的 Godot，所以在 15:00 前開始的大型工作要由執行者自行在 15:00 前完成或停止。

## 6. 補充：自動化測試必須靜音（Owner 指令，2026-12-27 約 16:42，立即生效）

> 部 Mac mini 嘅喇叭不斷播出你測試 game 嘅音效／音樂（過去 3 個鐘：Godot 約 55 次、Playwright WebKit 約 130 次、chrome-headless-shell 約 36 次），Owner 喺屋企聽到好滋擾。請將所有自動化測試改成靜音。
>
> 只改測試／自動化路徑，唔好改玩家正常玩時嘅聲音行為；正式版 game 照常有聲。
>
> 將「自動化測試必須靜音」寫入你嘅代理守則／記憶，之後新 session 同 subagent 都要跟。
>
> 唔好郁部機系統音量，唔好 kill 其他程式，唔好碰你 repo 以外嘅嘢。

| 編號 | 需求 | 如何執行 | 測試 |
|---|---|---|---|
| RES-07 | Godot 靜音 | 閘在每個 Godot 指令前面加 `--audio-driver Dummy`，指令自己寫的其他 driver 會被拿走 | `tests/gate.py` |
| RES-08 | Chrome 靜音 | `web.mjs`、`loader.mjs` 啟動時有 `--mute-audio` | `tests/gate.py` 掃描 |
| RES-09 | Playwright 靜音 | 只經 `tests/silent.cjs` 載入。WebKit 沒有靜音選項，音量 0 仍然會開喇叭；所以在頁面載入前拿走 Web Audio，Godot 就會用不發聲的 driver。Chromium 加 `--mute-audio` | `tests/gate.py` 掃描 |

界線：遊戲的程式和網頁一行都沒有改，玩家照常有聲。代價：用 Playwright 玩的時候看不到聲音部分的錯誤；`web.mjs` 在 Chrome 內仍然會載入聲音。
