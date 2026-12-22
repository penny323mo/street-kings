# 01 — Game Design Document

狀態：PROPOSED DESIGN｜版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22。所有時間、範圍、倍率為**首輪調校值**，存於 data resource，Phase 1–3 會改。幀數一律以 60 Hz simulation tick 計（1f = 16.67 ms）。

## 1. 比賽規則

正式 3x3 的核對來源：FIBA 規則簡介（[FIBA](https://about.fiba.basketball/en/news/simple-fast-entertaining-get-to-know-the-rules-of-fiba-3x3-basketball)）及 [Wikipedia 3x3](https://en.wikipedia.org/wiki/3x3_basketball)，查閱 2026-12-22。2026 年版規則書全文未能成功讀取，條文級細節為 UNVERIFIED。

| 規則 | FIBA 3x3 | 本作 Standard | 改動原因 |
|---|---|---|---|
| 場地 | 半場 15 × 11 m，一個籃框 | 相同 | 尺寸合理，亦方便重用真實空間感 |
| 得分 | 弧內 1、弧外 2 | 弧內 2、弧外 3 | 1/2 制令外線每球價值是內線兩倍，外線只需內線一半命中率便打和；2/3 制打和點是 67%，突破、中距離和外線才會並存。OD-03 可改回 |
| 時間 | 10 分鐘 | 5:00 或先到 21 分；Quick 3:00 或先到 11 分 | 手機短局。估算：每回合約 9 秒、每回合約 1.1 分，11 分約需 20 個總回合 ≈ 3 分鐘（ESTIMATE） |
| 領先兩分 | 官方簡介稱須領先兩分 | 不設 | 避免尾段拖長 |
| Shot clock | 12 秒 | 12 秒；到時前已出手的球按結果判定，空心入球照計，從未觸框而結束才算違例（`07` §4） | 節奏合適；提示在最後 5 秒出現 |
| 開始及死球 | 弧頂 check ball | 自動 check ball，1.2 秒內可行動（中位；持球者由籃底跑回時最多約 1.5 秒，CR-022） | 保留街頭感但不要求按鍵 |
| 入球後 | 對手由籃底取球，帶出弧外 | 對手直接在弧頂 check | 省去每球約 3 秒的低價值時間 |
| Clear ball | 守方取得籃板、抄截後須帶出弧外 | 保留：雙腳及球均出弧外 | 沒有它就會變成籃底亂鬥，外線空間也會消失 |
| 出界 | 對方球權 | 最後觸球者的對方 check；球檻反彈的室內場可關閉 | 相同 |
| 犯規 | 罰球、團隊犯規累計 | 投籃犯規：自動判球仍計分或重置球權；第 5 次團隊犯規起，每次附送一次「罰球」時機測試 | 手機上頻繁罰球會破壞節奏，但完全沒有犯規會令亂按抄截變成最佳策略 |
| 走步、二次運球 | 違例 | 由動作狀態機阻止，不吹罰 | 玩家不應因系統動畫而被罰；收球後只可傳、射、轉身 |
| 爭球 | 守方球權 | 守方球權 | 無須跳球小遊戲 |
| Goaltending | 違例 | 投籃球下降、高於框面、未觸框而仍可能入，或在框面圓柱上方觸球：計入球；上升中可合法封阻。完整次序見 `07` §4 | 必須有，否則高大中鋒無解 |
| Buzzer | 出手在前則有效 | 相同；同一時刻視為未趕及 | 避免爭議 |
| 分值判定 | 按起跳位置 | 起跳前最後著地雙腳；踏線算兩分 | 相同原則 |
| 加時 | 先得 2 分勝 | 下一個入球勝（黃金入球），shot clock 仍生效 | 手機上清楚易明 |

規則變體由 `RuleSetData` 提供：`QUICK`、`STANDARD`、`FIBA_LIKE`、`TRAINING`。**Rule Engine 不讀動畫或 UI，只讀 simulation event。**

### 比賽狀態
`LOADING → INTRO → CHECK_BALL → LIVE → DEAD_BALL → (CHECK_BALL | OVERTIME_CHECK | FINISHED)`；`PAUSED` 是覆蓋層，不改變底層狀態。每個非 LIVE 狀態都有最長時間；超時則強制走向 `CHECK_BALL` 並記錄 `ERR_MATCH_WATCHDOG`，防止死鎖。

## 2. 控制模式選擇

| 準則 | A 固定一人 | B 全隊切換 | C 攻守不同 |
|---|---|---|---|
| 沉浸感與角色養成 | 高 | 低 | 中 |
| 手機操作負擔 | 低 | 高：切換又遮屏 | 中：規則要另學 |
| 隊友 AI 要求 | **極高** | 中 | 高 |
| 無球時的沉悶風險 | 高，須主動設計 | 低 | 中 |
| 未來多人 | 天然一人一角 | 需重新設計 | 需重新設計 |
| 失敗風險 | AI 差則整個遊戲差 | 操作雜亂 | 兩者兼有 |

**建議：A（與 Owner 偏好一致）**，但附帶條件：
- 無球玩家必須有動作可做：要球、指示掩護、空切、設擋、卡位（§5）。
- 建立 fallback：若 Phase 3 AI gate 失敗，啟用 **A+**：僅在防守籃板或傳球出手後，可選擇「跟球切換」。此能力在架構上只是把 `PlayerIntent` 來源重新指派，不另寫系統。

## 3. 動作清單與分期

| 類別 | P1 技術驗證 | MVP（P2–P5） | 後續 | 高階技巧（由輸入時機產生，不是獨立按鍵） |
|---|---|---|---|---|
| 運球 | 運球、左右換手、急停 | Crossover、Hesitation、Behind-the-back、Spin、Step-back | Snatch-back（Through-legs、In-and-out、Hop 已於 CR-020 加入） | 在對手重心錯邊的 10f 內接突破 |
| 終結 | 跳投、上籃、入樽 | Pump fake、Fadeaway、Reverse layup | Hook、Floater、Alley-oop | 空中由上籃改傳球；空中換手（翻球）避阻攻；歐洲步 |
| 傳球 | 胸前傳球 | Chest、Bounce、Lob | No-look（只是假視線，不加速度） | 領前傳球 |
| 戰術 | — | 要球、空切、呼叫掩護、Pick and Roll／Pop | Hand-off、Off-ball screen 呼叫 | 掩護方向誘導（slip） |
| 防守 | — | 站姿、滑步、Contest、Steal、Block、Box-out、Rebound | Chase-down、Switch 呼叫、包夾呼叫 | 預先站位食 Charge、逼向弱手 |

## 4. 核心對抗：重心與空間

每名球員有四個可觀察狀態：位置／速度、`facing`、`weight_shift`（−1 左至 +1 右）、`balance`（0–1）。

- 防守者為了跟上，必須把重心壓向預測方向。**進攻動作本身不會「撞倒」人；它只懲罰壓錯重心的人。**
- 對手 `weight_shift` 與突破方向相反，且絕對值 > 0.6：防守者轉向需額外 8–14f（reaction penalty）。
- 同時 `balance` < 0.25：短暫失位（stumble）18f。每次進攻回合最多一次，避免連續絆倒。

### 首輪 frame data

| 動作 | Startup | Active（換手／位移） | Recovery | 可取消窗口 | 體力 | 代價／反制 |
|---|---:|---:|---:|---|---:|---|
| 換手 | 4 | 8 | 4 | 全程可接移動；需要球的動作等 catch（27f） | 1 | 球離手約 23f，路徑上可抄 |
| Crossover | 4 | 9 | 6 | Active 六成後可接射／傳／收尾，完結後可接下一招 | 6 | 站定不跟重心即可守住；球離手約 21f，路徑上可抄 |
| Hesitation | 5 | 9 | 5 | Active 後半可接 Drive／射 | 4 | 不後退、貼住即可 |
| Behind-back | 5 | 10 | 6 | 同上 | 7 | 難抄，但前進量少 |
| Spin | 8 | 16 | 10 | Active 後半可接 layup | 10 | 失去視線 14f；協防者可伏擊 |
| Step-back | 5 | 12 | 7 | 同上 | 10 | 射球 balance −0.25 |
| Through-legs（CR-020） | 4 | 8 | 5 | 同 Crossover | 4 | 位移少，單用難以擺脫 |
| In-and-out（CR-020） | 4 | 10 | 5 | 同上 | 4 | 不換手；守住原位即可 |
| 前跳步 Hop（CR-020） | 6 | 10 | 6 | 落地可接收尾 | 8 | 要有前方空間 |
| Pump fake | 5 | 8 | 7 | Active 後可接 drive（用盡一次運球後只能傳射） | 3 | 對手不跳則浪費 shot clock |
| Steal | 6 | 4 | 22 | 無 | 8 | 落空即被過；背後伸手＝犯規率上升 |
| Block jump | 7 | 14 | 26 | 無 | 12 | 食假動作即讓出空位 |
| Contest 舉手 | 3 | 維持 | 6 | 可接滑步 | 2/s | 干擾較 block 低但安全 |

四連招（CR-021）：不推桿連按花式，第一、二下是 Crossover 和 Through-legs，第三、四下是該角色專屬動作。新增橫移大步 Side（5／12／6）、肩撞 Bull（5／14／6）、背身單打 Post（5／16／6），見 [CR-021](change-requests/CR-021-IDENTITY.md)。

花式的次序、方向、連招加成、入樽／上籃判定及大招見 [CR-020](change-requests/CR-020-PLAY-DEPTH.md)；上表 Crossover、Behind-back、Step-back 的 startup／active／recovery 已由 CR-020 縮短（原 6/10/8、8/12/8、7/12/10）。

Startup／Active／Recovery 是**身體**時間，不代表球已回手；球的 release、離手及 catch 由 `07` §6 時間線決定。

**輸入反應規格：** 移動由觸控到 simulation 開始改變速度 ≤ 1 tick；動作按鍵 ≤ 1 tick 內必有一種回應：進入 startup、進入 8f buffer、排入 queued intent（等球回手）或被拒；四種都有可見回饋（`09` §2.1）。視覺延遲另計，見 `12-PERFORMANCE-BUDGET.md`。

### 防止單一無敵招式
1. **習慣化（habituation）**：同一動作在 8 秒內重覆，防守者對它的 reaction penalty 依次為 100% → 70% → 40%。這是「對手學懂」，對 AI 和真人玩家的角色一致適用。
2. 每招都有明確反制（上表）。
3. 體力：連招令 `stamina` 下降，低於 30% 時 σ、加速度和跳躍高度均變差。
4. 自動化檢查：simulation 內任何單一動作序列的每回合得分（PPP）若比次佳高 20% 以上，列為平衡缺陷。

## 5. 無球深度

| 指令 | 輸入 | 效果 |
|---|---|---|
| 要球 | Pass | 提高你的傳球效用；若傳球路線被封，持球 AI 會搖頭而不是硬傳 |
| 空切 | 向籃框推桿＋Drive | 防守者看不到你（背對或 > 110°）時得到 6f 先機 |
| 設擋 | 靠近持球者防守人時長按 Skill | 站定 12f 後成為合法擋人；移動擋人會犯規 |
| Roll／Pop | 擋人後推桿向籃／向外 | AI 持球者會重新評估 |
| 呼叫掩護 | 持球時按 Call | 最近的合適隊友擋，箭頭顯示他會去哪一側 |
| Box-out | 球出手後靠近對手按 Defend | 建立身位；按籃球落點而非最近對手 |

無球時間上限目標：非觸球玩家每 6 秒內至少出現一次「有價值選擇」（被判定為可空切、可擋、可補位或可卡位）。由 telemetry 量度。

## 6. 體力
`stamina` 0–100。衝刺 −8/s，步行 +6/s，站立 +10/s，死球 +15。低於 30：最高速度 −6%、加速度 −15%、投籃 σ 按 `07` §5 增加。不設完全脫力，避免失去操控感。

## 7. 新手與高手

| 層次 | 新手 | 熟手 | 高手 |
|---|---|---|---|
| 射球 | 有空就射 | 控制 release 到 good window | 創造 0.4 秒空檔並於 perfect window 出手 |
| 突破 | 連按 crossover | 看重心才出招 | 用 hesitation 誘重心，再看協防者決定傳射 |
| 防守 | 追球、亂抄 | 站在人與籃之間 | 逼向協防一側，預讀傳球線 |
| 無球 | 站着等 | 會要球、空切 | 用掩護角度令防守二選一 |

輔助（預設開）：Release 提示環、傳球目標自動選擇、滑步吸附（最多 0.15 m/s，不可跨過人）。關閉輔助沒有數值加成，只有更準確的控制。

## 8. 模式

| 模式 | Phase | 說明 |
|---|---|---|
| Practice、Shooting／Dribbling training | P1 起（開發工具），P5 正式 | 無對手或一個可配置的木人，顯示 release 誤差與命中率 |
| 1v1 Challenge | P2 | 本身就是核心對抗的驗證場 |
| 3v3 Quick／Street Match | P3 | 主模式 |
| Tutorial | P5 | 六課：移動、射、突破、防守、無球、籃板；以完成動作而非閱讀通過 |
| Hold the Court（守場） | P5 簡版，P6 完整 | 連勝挑戰，對手讀你的習慣 |
| Challenge | P6 | 情境題：12 秒內以 pick and roll 得分等 |
| Career | P6 | §9 |
| League／Tournament／Team management | P6 | 共用 bracket 與 roster 資料 |
| Local multiplayer | P6 研究 | 桌面／iPad 多手掣可行性較高；單部 iPhone 不建議 |
| Online、Ranked | P8 | 見 Master Plan 第 17 章 |

## 9. Career
結構：四個地區 × 每區 3–4 支球隊 × 一名球場霸主，之後是六隊聯賽。全長目標 8–12 小時（ESTIMATE）。

- **進程不靠刷：** 地區解鎖條件為擊敗指定球隊或完成風格挑戰，不是累積點數。
- **名聲（Rep）** 由打法標籤組成，例如「傳球手」「鐵防」，影響誰願意入隊及誰會挑戰你。
- **宿敵：** 兩名會記住上次對戰方式的對手，每次換一個反制打法。
- **隊友默契：** §10。
- **劇情成本控制：** 文字＋角色立繪式 3D 半身鏡頭；不做全程配音及過場動畫。
- 生成式隨機挑戰只負責組合已測試的規則變體，不生成劇情。

## 10. 默契系統的實際機制
記錄玩家最近 60 次決策，歸入六個情境桶（突破遇協防、擋拆遇 switch、轉移進攻……），每桶統計選擇分佈。隊友的 utility 內，`expected_player_choice` 以該分佈作 prior，權重隨默契等級由 0.1 升到 0.5。

- 不提供命中率或屬性加成。
- 玩家可在 Tape 畫面看到「阿 K 開始預期你會傳底角（7/10 次）」。
- 風險：樣本少會過度擬合，因此以 Dirichlet 平滑（每選項起始計數 2），並有 REQ-AI-013 驗收。

## 11. 商業模式
建議 premium 買斷或「免費試玩＋一次性解鎖」。**不設抽卡、不售屬性。** 是否收費為 OD-06；這會影響 Vercel 方案（Hobby 只限非商業用途）及 App Store 設定。
