# 09 — 操作、鏡頭、UX 與 Game Feel

狀態：PROPOSED DESIGN｜版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22

## 1. iPhone 橫屏佈局

```text
┌──────────────────────────────────────────────────────────────────────┐
│ [II]        US 12   ◄ 1:47 ►   09 THEM              shot clock  08   │
│                                                                      │
│                                                                      │
│                     （球場／籃框清晰區，不放 UI）                    │
│                                                                      │
│                                                          ( CALL )    │
│                                                  ( PASS )            │
│      ╭───╮                                                 ╭─────╮   │
│      │ ● │  floating stick                    ( SKILL )    │SHOOT│   │
│      ╰───╯                                                 ╰─────╯   │
│   stamina ▂▂▂▂▂▁                                     ( SPRINT )      │
└──────────────────────────────────────────────────────────────────────┘
   ← safe area →                                          ← safe area →
```

- Stick 的**落指區**是左邊 0–27.5% 寬（扣除 safe area）、下 70% 高；死區 8%，外圈 85% 即全速。落指後該手指已被 stick 捕捉，可拖入中央區而不失效。
- 主鍵直徑 ≥ 72 pt，副鍵 ≥ 56 pt，間距 ≥ 10 pt。
- 中央 45%（27.5–72.5% 寬）及籃框投影區永不放可操作 UI，亦不接受新的落指；右邊 72.5–100% 放按鍵。原先左 40% 落指區與中央區重疊 12.5%（844 pt 寬時約 106 pt），已取消。
- 844×390 pt、safe area 47 pt 時，左右各有約 185 pt 可用；右邊兩欄按鍵需 56＋10＋72 = 138 pt。最窄支援機型須在 P1-T14 實測拇指可達範圍；按鍵放大至 130% 時需 176 pt，仍容得下，但只餘約 9 pt。
- 所有 UI 尊重 safe area 及 home indicator；可搬動、縮放 80–130%、改透明度，並可整體左右反轉。

## 2. Context mapping

| 控制 | 持球 | 隊友持球 | 防守 | 無主球 |
|---|---|---|---|---|
| Stick | 移動 | 跑位 | 移動；自動保持面向對手 | 追球 |
| SHOOT | 按住準備、放手出手；近框按推桿方向選上籃／入樽 | 要求 alley-oop（後續） | Contest／Block（輕按舉手，向上掃跳） | 起跳搶籃板 |
| PASS | 輕按：最佳目標；按住＋推桿：指定方向；向上掃：lob；向下掃：bounce | 要球 | Steal | 撥球 |
| SKILL | 掃方向：左右＝crossover、下＝step-back、上＝hesitation、圓弧＝spin | 按住＝設擋 | 按住＝防守站姿；放開推桿時自動跟住自己的對手（CR-029 A6） | Box-out |
| CALL | 呼叫掩護 | 指示隊友單打／重組 | 呼叫換防／協防 | — |
| SPRINT | 突破加速 | 空切 | 追防 | 追球 |

**避免過多手勢：** 所有掃動均有單按替代；spin 圓弧可改為「下掃後左右」。P1 只開 SHOOT、PASS、SKILL、SPRINT 四鍵。CALL 是否應併入 PASS 長按，須在 P3 以錯誤率決定。

Gesture 判定：起點後 24 pt 或 90 ms 決定方向；方向扇區 70°，留 20° 模糊帶；模糊則作輕按並記錄，供調校。

**CR-026 新增：** 掩護叫出後，`CALL` 掣改為「切入」，旁邊出現「拉出」（鍵盤 L／H，手掣 Y／下鍵），不按則由隊友自行判斷。運球中拉桿向後＋`SHOOT`＝後撤步跳投。

### 2.1 Buffer、queued intent 與拒絕
運球離手約 23 ticks，v0.2 R1 的單一 8-tick buffer 會令第 5 tick 按下的射球在球回手前過期。現分開四種結果，每次按鍵必定得到其中一種，並有一個最終結果：

| 結果 | 何時 | 壽命 | 回饋（≤ 50 ms 開始） |
|---|---|---|---|
| `STARTED` | 現在合法 | — | 正常按鍵及動作 |
| `BUFFERED` | 等**身體**窗口（recovery 未完） | 8 ticks，過期為 `EXPIRED` | 按鍵外圈短亮；過期變灰 |
| `QUEUED` | 動作需要球，而自己的運球在空中 | 至該次 catch（連接球窗最多 +2 ticks）；綁定 `possession_id` | 外圈按 catch 倒數填滿＋light haptic；catch 時角色立即做動作 |
| `REJECTED` | 此球權狀態下不可能成立 | 0 | 灰閃＋不同 haptic，並記原因 |

例：第 6 tick 按住 SHOOT → 即時 `QUEUED`，球彈回膝高、手拿得到的同一 tick 進入射球 startup（約第 18 tick；2026-12-22 前要等到第 27 tick）。離手後首 4 ticks 內按下則即時 `STARTED`。花式同樣在膝高接手（CR-020；任何時刻按下最多等 12 ticks，原為 31）。投籃時機由 startup 起計，不計排隊時間。

- **單一位置：** 只存一個 queued intent，後按取代先按（`REPLACED`）。同一 tick 多鍵：SHOOT > PASS > SKILL；其餘即時 `REJECTED`。SPRINT 是修飾，不佔位置。
- **動作期間的按鍵（KI-24，2026-12-22 按 Owner 試玩修訂）：** 運球動作、接球及假動作期間按下 SHOOT、PASS、SKILL，由輸入層保留最後一次，到身體可以接受時才送出；失球、暫停即清空。動作 active 段完結後，SHOOT 及 PASS 可直接接上，毋須等 recovery。
- **投籃鍵（CR-068）：** 按的時間決定動作。雙腳離地前放手（少於 0.2 秒）＝假動作；按得更久＝射球，放手時間決定準繩。觸控、鍵盤、手掣相同；向下掃亦是假動作。設定「一按即射」開啟時，輕點由遊戲在尚可的時機代為放手。拇指可由 SPRINT 直接滑到其他鍵。
- **花式鍵（CR-020）：** 輕按＝按左桿方向出招；掃動＝按掃動方向。不推＝原地插花；向框＝前跳步；離框＝後跳步；空手一邊＝crossover（衝刺中為背後換手）；持球手一邊＝假變向（衝刺中為轉身）。招式 active 六成後可接 SHOOT／PASS／收尾，完結後可接下一招。
- **投籃鍵（CR-020）：** 鍵面即時顯示「投籃／上籃／入樽／翻球」。衝刺（或放開 0.4 秒內）攻框為入樽，不衝刺為上籃；按下一刻決定，排隊等球期間不減速。起跳後再按為翻球；起跳前按花式為歐洲步。
- **大招鍵：** 能量滿時發亮；鍵盤 O、手掣十字鍵上。
- **收球：** 為射球或傳球收球時，手會迎向剛離手或已彈到膝高的球，不必等球彈回腰間。輕按到出手 typical 約 0.48 秒（原為 0.89 秒，SIMULATED）。
- **放手（鍵盤及手掣）：** 接球前已放開 SHOOT 視為收回，`CANCELLED_BY_RELEASE`，不可到 catch 才突然射出。
- **射球、上籃、入樽：** 同一 SHOOT 意圖，在 catch 時按位置及推桿決定。
- **急停、變向：** 腳步輸入從不排隊，即時生效；queued intent 保留。令手到不了 catch 位置時按漏接處理。
- **被抄、被撞失球：** 優先於同 tick 一切輸入；queue 立即清空（`CLEARED_LOST_BALL`）。仍按住的按鍵不會變成防守動作，須重新按下。
- **暫停或背景：** 凍結；恢復時清空 queue 並釋放所有按鍵。

參考模型：[`input_queue.py`](evidence/phase0-r2/calc/input_queue.py)，10 個案例及兩個 mutant。27 ticks 是否仍覺得慢，只能由 P1-T10、T21 真機判斷。

## 3. Desktop

| 動作 | Gamepad | 鍵鼠 |
|---|---|---|
| 移動 | 左桿 | WASD |
| Skill | B／○，或右桿方向 | I，或方向鍵 |
| 大招 | 十字鍵上 | O |
| Shoot | X／□ | Space |
| Pass | A／✕ | J；方向由 WASD |
| Lob／Bounce | LB／RB＋Pass | U／M |
| Sprint／防守站姿 | RT／LT | Shift／K |
| Call | Y／△ | L |

全部可重新指派。輸入裝置切換時 1 幀內更換提示圖示。

## 4. 投籃介面
按下 SHOOT 進入動作；角色腳邊及手旁有細小弧形提示，**不使用置中大型 meter**。放手偏早／遲以顏色、方向箭頭及文字顯示。高手可關閉。動作按時間而非按幀判定，並扣除估算的顯示及輸入延遲（校準畫面 −50 至 +100 ms），避免不同裝置不公平。

### 輸入時間戳
每個 press／release 記錄 `t_event`（系統事件時間）、`t_receive`（遊戲收到時間）、`t_uncertainty` 及來源。判級只用 `t_event`，不用 render frame 編號。

Godot 4.7 的 `InputEvent` 文件沒有 timestamp 欄位；預設每個 process frame 才 flush 一次輸入，`agile_event_flushing` 可在每個 idle 及 physics frame 前 flush（[ProjectSettings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html)），但低 FPS 時多個 physics tick 仍會連續補跑，不能恢復真正時間。

**以下是離線模型，不是真機實測。** 假設 release 誤差在 ±100 ms **均勻分佈**、輸入相對 frame 的相位均勻，perfect ±25、good ±66：

| 判級時間來源 | 30 FPS 判錯 | 60 FPS | 120 FPS | P95 時間誤差 |
|---|---:|---:|---:|---|
| 接收時刻 | 33.5% | 16.7% | 8.3% | 31.7／15.8／7.9 ms |
| 接收時刻減半幀 | 17.0% | 8.5% | 4.2% | 15.8／7.9／4.0 ms |
| 系統時間戳，±1 ms | 1.1% | 1.1% | 1.1% | 1.0 ms |

若玩家誤差改為常態分佈（SD 27／44／75 ms），接收時刻的判錯率在 30 FPS 為 35.4／35.1／28.4%，60 FPS 為 17.5／18.0／14.2%。具體比例取決於假設，但在這些假設下，接收時刻都不足以支持 ±25 ms 窗口。
- **Web：** 以 `JavaScriptBridge` 讀 pointer event 的 `timeStamp`；REQUIRES PROTOTYPE。
- **iOS：** 可能需要小型 native plugin 讀 `UITouch.timestamp`，這會是 ADR-002 的例外，須 OD-20 批准；P1-T14 先量度沒有 plugin 的實際誤差。
- 取不到可靠時間戳時，結果標 `t_uncertainty`，相關 gate 為 PENDING；**不可暗中放寬 ±25 ms**。

測試：
1. 注入同一組帶時間戳 release（包括 ±24.9、±25.1、±65.9、±66.1 ms 邊界），以 30、60、120 render FPS 執行；判級必須 100% 相同。
2. 真機對照 ≥ 60 次，`t_event` 誤差 P95 ≤ 4 ms；方法及誤差預算見下。
3. 120 FPS 只作輸入測試，不代表承諾 120 FPS 畫面。

#### 4 ms 驗收的儀器及誤差預算
分兩段量度，不可混為一個數字：

| 段 | 量度 | 儀器 | 要求 |
|---|---|---|---|
| A 軟件管線 | 遊戲判級用的 `t_event` 對照系統 `UITouch.timestamp`（Web：pointer `timeStamp`） | 同一時鐘的軟件 log，≥ 1,000 次 | 差異 ≤ 0.1 ms；30／60／120 FPS 相同 |
| B 物理 | 手指或導電觸頭真正離屏 對照 `t_event` | 觸頭電路加 LED，連同螢幕閃光同框；相機 ≥ 960 fps（每格 1.04 ms），≥ 60 次；先扣除並申報固定延遲 | 扣除固定值後 P95 ≤ 4 ms；儀器不確定度須 ≤ 1 ms |

- iPhone 240 fps 慢鏡每格 4.17 ms，**不足以**驗收 4 ms，只可作初步觀察。
- 觸控取樣本身亦會用掉預算。離線計算（均勻相位、已扣固定延遲）：取樣率 60 Hz 的 P95 為 7.9 ms，120 Hz 為 3.96 ms，240 Hz 為 1.98 ms；120 Hz 再加 1 ms 儀器誤差便是 4.6 ms。Owner 手機的實際取樣率未知，REQUIRES PROTOTYPE。
- 因此 4 ms **可能受硬件限制而不能達到**。標準不變：未達即記未通過，保留數據，由 Owner 以 CR 決定；不可事後放寬或只報 A 段。
- 960 fps 相機或觸頭裝置未有，亦未批准購買；沒有時 B 段為 PENDING。

## 5. 鏡頭比較

| 方案 | 優點 | 問題 | 決定 |
|---|---|---|---|
| Broadcast 側面 | 熟悉、全場 | 半場深度差、籃框在邊 | Replay 用 |
| Isometric | 穩定、清晰 | 籃框高度難判斷、氣氛弱 | 無障礙選項 |
| Player-centric 背後 | 沉浸 | 遮隊友及防守、易暈 | 否 |
| Half-court 後方 | 框永遠在前、方向一致 | 遠離框時球員細 | 基底 |
| Dynamic follow | 兼顧 | 可能突然轉動 | **以半場鏡為基底，加有限度跟隨** |

### 建議參數
鏡頭在弧頂後上方，望向籃框；俯角 22–28°，FOV 38–46°。Yaw 限 ±12°，角速度 ≤ 25°/s。跟隨加權：玩家 0.45、球 0.35、籃框 0.20。進攻與防守使用同一軸線，**不在球權轉換時反轉**，令推桿方向長期不變。

- Stick 方向以鏡頭平面計；鏡頭微轉時，已按住的 stick 方向鎖定於世界座標，放手後才更新，避免角色自行拐彎。
- 遮擋：對擋住玩家的隊友做 dither fade，不移動鏡頭；圍欄放在鏡頭後或自動隱藏。
- 籃框擋人：籃板接近籃底時變為 40% 不透明，框保持實色。
- 手機可讀性：在 6.1 吋螢幕，1.85 m 玩家最少約佔 11% 畫面高；不足則收窄 FOV。
- 特寫：LIVE 期間不切鏡。入球後死球期鏡頭推近並在左上角彈出 ≤ 1.2 秒籃網特寫（設定「特效」可關閉）。例外（CR-020）：放大招時畫面切到角色面部，模擬同時停住 26–40 ticks，不會錯過任何操作。

## 6. Game feel

| 效果 | 規格 | 限制 |
|---|---|---|
| Hit stop | 入樽 67 ms、大招 0.43–0.67 s | 模擬與畫面一齊停住，之後重設輸入時鐘；不寫入重播；多人只作本地表現 |
| Screen shake | 入樽 0.18 s、最大畫面 0.8% | 可設 0–100% |
| Slow motion | 只在比賽致勝球落框後 | LIVE 決策期間不用 |
| Ball trail | Perfect、lob | 不改球大小 |
| Perfect release | 金色短弧＋清脆聲＋light haptic，延遲 ≤ 50 ms | 不透露必入 |
| Dunk | 框震、重低音、medium haptic | |
| Crowd | 按比分、連勝及事件調整 | 不蓋過球聲 |

聲音提示優先次序：球接觸 > 隊友呼叫 > shot clock > 鞋聲 > 觀眾 > 音樂。Web 的 sample 播放不支援 AudioEffect 與 reverb，因此場地 reverb 要預先錄入素材或接受較乾的聲音。

## 7. 畫面流程
`Boot → Title → Home（Play / Practice / Characters / Settings）→ 選人及對手 → Loading → Match → Result + Tape → 再戰或返回`。

由結果畫面到下一場 LIVE 目標 ≤ 8 秒（原生）。每頁最多一個主操作。Home 不設每日紅點、倒數及抽獎。

## 8. 無障礙與本地化
- 色覺形狀記號、文字 100–150%、減震、減閃、單按替代、release 輔助、可關閉 haptic。
- 語言：繁體中文、英文先行；日文、簡體於 P7。字串全部用 key，中文字型做 subset。
- VoiceOver 支援選單；即時比賽不承諾完整非視覺可玩。

## 9. Web 特別處理
- 首次觸碰才啟動音訊及要求 fullscreen。iOS Safari fullscreen 有已知限制（Godot [#89220](https://github.com/godotengine/godot/issues/89220)），故必須在有瀏覽器列時仍可玩；直向時顯示轉向提示。
- 關閉頁面捲動、雙擊放大及邊緣返回手勢的干擾；stick 起始點離左邊緣 ≥ 24 pt。
- Safari 多點觸控 index 有已知問題（[#95941](https://github.com/godotengine/godot/issues/95941)），P1 須以真機測試同時移動、按鍵、掃動。
