# Amendment 002 — 自主端到端開發授權

| 項目 | 內容 |
|---|---|
| 發出 | Project Owner，2026-12-22，於 Claude Code 對話直接發出 |
| 效力 | 立即生效；**取代** Phase 0–R2 期間「逐 Phase 由 Owner 批准」的模式 |
| 性質 | 本文件是原文摘要；與舊文件衝突時以本文件為準。舊文件及 Git 歷史保留作追溯 |

## 1. 已授權
- 完成 Phase 0 修正，並連續執行 Phase 1 至 7，直至離線單機產品交付；不在 Phase 之間停下。
- 日常設計、工程、素材（免費及授權合適）、平衡、重構、測試、分支、PR 及合併，由 agent 自行決定。
- 從官方或可信來源安裝免費開發工具；大型檔案優先放外置 SSD。
- Private GitHub 同步；在現有免費額度及條款內部署**非公開** Vercel preview。

## 2. 仍然不獲授權
| 事項 | 處理 |
|---|---|
| 任何付費、購買、訂閱、付費 API | 先問 Owner |
| 公開發行、App Store 提交、不受限的 production URL、把 repo 改為 public | 先問 Owner |
| 破壞 Owner 在專案以外的資料；觸及其他 project | 禁止 |
| Force push、改寫 `main` 歷史、移除 `phase0-submitted-v0.1` tag | 禁止 |
| 常駐 daemon、cron、LaunchAgent、自動重啟服務 | 禁止 |
| 秘密、密碼、簽署資料入 repo | 禁止 |
| 刪測試、降低驗收標準來換取 PASS；捏造截圖、數字、真人意見、真機或獨立審核證據 | 禁止 |

## 3. 四種驗收互相獨立
| 狀態 | 誰可以記錄 |
|---|---|
| `ENGINEERING_ACCEPTED` | 開發 agent，附測試證據 |
| `INDEPENDENTLY_VERIFIED` | 只限另一個審核 context 或審核者；作者自檢不算 |
| `DEVICE_VERIFIED`／`HUMAN_VALIDATED` | 只限真機或真人結果 |
| `OWNER_ACCEPTED` | 只限 Owner，於完整可玩成品交付時 |

其他證據標籤：`TARGET`、`ESTIMATE`、`SIMULATED`、`AUTOMATED_VERIFIED`。缺少真機只阻擋該項真機聲明，不阻擋其他實作。

## 4. Phase 轉換
跑驗收測試 → 處理風險 → 內部審查 → 修正阻擋項 → 記錄證據 → commit／push → 更新 `state/` → 自動開始下一個 Phase。Gate 不過即自行修正，不自動轉為 Owner 提問。

## 5. 何時才找 Owner
新付費；只有 Owner 可做的密碼、生物認證或實體操作；公開發行；不可逆的資料破壞；放棄籃球或 3v3 等根本願景改變。即使如此亦先隔離該項，其餘繼續，並盡量合併為一次請求。

## 6. OD 決議（按授權，2026-12-22）
| OD | 決議 |
|---|---|
| 01 | Godot 4.7.2 stable、typed GDScript。4.8 剛發布 12 日、未有 patch；P7 前重評 |
| 02 | 以 iPhone 12 級別為保守效能基準；真機未有前用代理測試並標明 |
| 03 | 2／3 分制 |
| 04 | 固定控制一人；A+ 切換保留作後備 |
| 05 | 用免費授權及程序化生成素材自製六名原創角色，不假設付費美術 |
| 06 | 離線 premium 體驗；無廣告、無抽卡、無付費變強 |
| 07 | 只上載條款容許的素材；host 不合適時交付本機 Web 及原生版本 |
| 08 | P1 優先可重建素材（程式生成＋可重新下載＋checksum）；生成腳本入 Git。不要求買 SSD |
| 09 | 暫不啟用 Git LFS |
| 10 | 批准安裝免費工具；放 `/Volumes/Ext/GameProjects/StreetKings/tools/` |
| 11 | 不購買 Apple 會籍；沒有簽署時先做 Web 及 macOS |
| 12 | 目標 60 FPS；經驗證的穩定 30 FPS 可作 Web 後備，須標明 |
| 13 | Perfect 不必入；技術時機加物理結果 |
| 14 | Street Kings 為暫名 |
| 15 | Owner 不計入開發人手 |
| 16 | 准許合適授權的 AI 輔助素材，須記錄來源；受限素材不可上載到未授權 AI 服務 |
| 17 | CR-001 至 CR-020 全部接受為基線；日後 CR 自行處理並記錄前後對照 |
| 18 | Repo 維持 PRIVATE；准許非公開 preview，單一部署途徑 |
| 19 | 45 格矩陣作初始設計基線；校準與驗證分開 |
| 20 | 採用最可靠的可行方案，毋須另批 |
| 21 | 動作清理由自動化及程序修正處理，不轉給 Owner |

ADR-001 至 011 連同 R1、R2 修訂建議：接受為實作基線，實作證據不符時以新 ADR 取代。

## 7. 舊條文的取代
下列文字只保留作歷史，不再生效：`13` 的「沒有任何 Phase 1 工作獲授權」、`17` 的「Owner 接受才進 main」及「首次部署由 Owner 親手發布」、`20` 的「只有設計」與 OD-18 流程、Master v0.2 第 27 章「全部 PENDING」及文末狀態、Review Package 的停止要求。
