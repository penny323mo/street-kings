# 14 — Risk Register

版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22。概率 P、影響 I 為 1–5 的判斷，不是統計數字；Severity＝P×I。v0.1 時首十項即 Top 10；R1 後以 Severity 欄為準。

| ID | 風險 | P | I | S | 偵測 | 緩解 | Fallback | Residual | Decision trigger |
|---|---|--:|--:|--:|---|---|---|---|---|
| RISK-01 | 找不到風格一致、授權清楚而足夠的籃球動作；22 個 P1 clips 清理可達 33–110 h | 5 | 5 | 25 | P1 覆蓋表、首六個 clip 工時 | CC0 骨幹、AN-03、CMU、自錄；CP-1 六 clip 自動化試驗；早試付費包 | 減招式、定格動漫風格 | 高 | 核心 clip 平均 > 5 h 或缺 3 個以上 |
| RISK-02 | 掌球、換手、入樽不自然 | 4 | 5 | 20 | 接觸掃描＋真人片評 | 彈道反求、metadata、IK、warp | 拉遠鏡頭、簡化手指 | 中高 | 兩輪未達 `06` §3 |
| RISK-03 | 技術上能玩但不好玩 | 4 | 5 | 20 | G2、G3 無獎勵重玩 | 1v1 先行、frame data、早期測試 | 重設核心 | 中 | 兩輪 < 60% |
| RISK-04 | 六名 anime 角色品質或成本失控 | 4 | 5 | 20 | P1 一角實際工時、P4 首角 | 共用骨架、模組服裝、部分委託 | 四角色／風格簡化 | 高 | 單角 > 60 Owner h 或評分 < 4 |
| RISK-05 | 隊友 AI 看似愚蠢，令固定控制失敗 | 4 | 4 | 16 | 蠢行為標註、情境集 | Utility 解釋、三人簡化戰術、隊友等級較高 | A+、2v2 | 中 | G3 隊友 < 3/5 |
| RISK-06 | iPhone Safari 崩潰、記憶體或效能不足 | 4 | 4 | 16 | P1 15 分鐘真機 | 單線程、sample audio、90 MB 貼圖、無 SubViewport | 桌面 Web＋TestFlight | 中高 | 兩輪仍重載 |
| RISK-07 | Owner 時間不足；P1 重估為 46／92／232 h | 5 | 4 | 20 | 每週實際工時 | 每次一個決定、短片、清楚 checklist | 減平台／角色 | 中高 | 連續三週 < 計劃 50% |
| RISK-08 | 範圍膨脹 | 4 | 4 | 16 | 未綁 REQ 的工作 | Phase gate、CR | 砍 P6、Web 次要功能 | 中 | P2 前加入內容系統 |
| RISK-09 | iPhone 原生無法穩定 60 FPS 或過熱 | 3 | 5 | 15 | P1 替身、P4 soak | 早測、LOD、減 outline／shadow | 30 FPS 省電、減人群 | 中 | 差 > 20% |
| RISK-10 | 單一 SSD 故障，連 Time Machine 一同失去 | 3 | 5 | 15 | 還原演練 | Git push；P1-T00 按 OD-08 方案（另一實體磁碟，或可重取素材＋加密異地）；P4 前加密異地 | 由來源重建 | 完成備份後低 | T00 未還原成功，或不可重取素材要求進入 |
| RISK-11 | 素材條款不容許 Web 提取或 AI 訓練 | 3 | 5 | 15 | 每素材 Web／AI 欄 | 避免 Mixamo；書面確認 | 換素材／付費 host | 中 | 條款不明即拒 |
| RISK-12 | Vercel Hobby 非商業、AI 訓練條款衝突 | 4 | 3 | 12 | 部署前條款檢查 | 首次部署設 OD-07 gate | Pro 或其他 host | 低 | 任何部署前 |
| RISK-13 | 投籃過易或不公平：v0.1 公式在 45 格全部高於目標 | 5 | 3 | 15 | 45 格矩陣、因果問卷、PPP | 顯示原因、P2 重校準 | 改 timing 倍率 | 低中 | 空位 PPP 無法防守 |
| RISK-14 | Agent context 流失或文件與程式不一致 | 3 | 4 | 12 | Reviewer 冷啟動 | 小任務、state、traceability | 退回 tag | 中 | 新 session 30 分鐘仍無法重現 |
| RISK-15 | Agent 虛報完成或審核互相附和 | 3 | 4 | 12 | 獨立重做、植入缺陷 | E1–E5、不同模型、Owner gate | 作廢證據 | 中 | 一次不實聲稱即擴大抽查 |
| RISK-16 | Godot 升級 regression | 3 | 4 | 12 | Golden replay／截圖 | 固定版本，gate 才升級 | 回退版本 | 低 | 升級測試失敗 |
| RISK-17 | GDScript 熱點超支 | 3 | 4 | 12 | 真機 profile | 攤分 AI、減配置、typed arrays | 簡化；最後才 GDExtension | 中 | Sim＋AI > 4 ms |
| RISK-18 | 兩個 renderer 外觀分裂 | 4 | 3 | 12 | 雙截圖 | 共用低階功能、P1 驗證 | Web 獨立簡化 material | 低中 | Shader 維護需兩份完整 source |
| RISK-19 | 內置 SSD 不夠 Xcode | 3 | 3 | 9 | T00 前空間檢查 | 外置 DerivedData、只裝 iOS | Owner 清理空間 | 低 | 預計剩餘 < 25 GB |
| RISK-20 | 名稱、角色或地標侵權／撞名 | 2 | 5 | 10 | P4、P7 檢索 | 原創紀錄、去品牌 | 改名／改設計 | 低 | 出現近似註冊 |
| RISK-21 | 市場不足或競爭者資源大 | 4 | 3 | 12 | Demo 意願、評論 | 離線、公平、默契與守場 | 以小型 premium 發行 | 中高 | G5 目標玩家無明確偏好 |
| RISK-22 | CI、LFS、Vercel 意外收費 | 2 | 3 | 6 | 每月額度 | US$0 budget、無 macOS runner | 本機 build | 低 | 到免費額 75% |
| RISK-23 | Web 混合 cache 或同 SHA 重建，測錯版本 | 3 | 3 | 9 | Digest 核對、回滾測試 | 以 digest 命名目錄、暫不 PWA | 清 cache | 低 | 任何 SHA 不符 |
| RISK-24 | App Store 規則或 SDK 改變 | 3 | 3 | 9 | 每 Phase 看 Apple 要求 | P7 留緩衝 | 延後 | 中 | Export 不支援新 SDK |
| RISK-25 | 未來連線需要重寫 simulation | 3 | 3 | 9 | P2 snapshot、P8 原型 | intent、固定 tick、sim/view 分離 | 1v1 或非同步 | 中 | 網絡 gate 失敗 |

| RISK-26 | 觸控時間戳不可靠，±25 ms 判級失真 | 4 | 4 | 16 | T14 高速攝影、多 FPS 注入 | Web pointer timeStamp；iOS plugin（OD-20）；分開量度軟件段與物理段 | 標示誤差，gate 保持 PENDING；120 Hz 觸控取樣單獨已可達 3.96 ms | 中 | 真機 P95 誤差 > 4 ms |
| RISK-27 | Private repo 沒有平台級審批，token 或 agent 可繞過 Owner | 3 | 4 | 12 | 部署紀錄稽核 | Token 不放 GitHub；Owner 親手發布 digest | 停止部署並撤銷 token | 中 | 任何無 Owner 紀錄的部署 |
| RISK-28 | 真實彈道令換手最快約 27 ticks，手感偏慢 | 3 | 4 | 12 | T10、T21 真機評分 | 身體先行、queued intent 加即時回饋、較低重心運球 | 另提 CR 調重力或 COR，不可瞬移 | 中 | 操作回應 < 4/5 |

R1 後按 Severity 排列，RISK-07 升至 20，RISK-26（16）高於 RISK-09、10、11、13（15）。編號不因排名改變。

## 十個最可能令項目失敗的原因
1. 籃球動作素材與清理成本。
2. 手和球始終不似真正接觸。
3. 沒有獎勵時不好玩。
4. 正式 anime 角色做不出或負擔不起。
5. 隊友 AI 令人不信任。
6. Web 目標消耗過多時間。
7. Owner 沒有足夠時間作人手判斷。
8. 在核心未證明前加入內容。
9. iPhone 過熱及掉幀。
10. 資料只在一隻 SSD 而失去。

## Recovery strategy
1. 凍結新增功能，保存失敗證據。
2. 以最細可重現場景分辨是設計、素材、引擎或實作問題。
3. 最多兩輪有明確假設的修正。
4. 按本表及 `13` §9 提交 pivot，不靜默降低標準。
