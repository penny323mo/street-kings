# 09 — 操作、鏡頭、UX 與 Game Feel

狀態：PROPOSED DESIGN｜版本 0.2（R1 修訂，PROPOSED）｜2026-12-22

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

- Stick 在左 40% 寬、下 70% 高任何位置出現；死區 8%，外圈 85% 即全速。
- 主鍵直徑 ≥ 72 pt，副鍵 ≥ 56 pt，間距 ≥ 10 pt。
- 中央 45% 寬度及籃框投影區永不放可操作 UI。
- 所有 UI 尊重 safe area 及 home indicator；可搬動、縮放 80–130%、改透明度，並可整體左右反轉。

## 2. Context mapping

| 控制 | 持球 | 隊友持球 | 防守 | 無主球 |
|---|---|---|---|---|
| Stick | 移動 | 跑位 | 移動；自動保持面向對手 | 追球 |
| SHOOT | 按住準備、放手出手；近框按推桿方向選上籃／入樽 | 要求 alley-oop（後續） | Contest／Block（輕按舉手，向上掃跳） | 起跳搶籃板 |
| PASS | 輕按：最佳目標；按住＋推桿：指定方向；向上掃：lob；向下掃：bounce | 要球 | Steal | 撥球 |
| SKILL | 掃方向：左右＝crossover、下＝step-back、上＝hesitation、圓弧＝spin | 按住＝設擋 | 按住＝防守站姿 | Box-out |
| CALL | 呼叫掩護 | 指示隊友單打／重組 | 呼叫換防／協防 | — |
| SPRINT | 突破加速 | 空切 | 追防 | 追球 |

**避免過多手勢：** 所有掃動均有單按替代；spin 圓弧可改為「下掃後左右」。P1 只開 SHOOT、PASS、SKILL、SPRINT 四鍵。CALL 是否應併入 PASS 長按，須在 P3 以錯誤率決定。

Gesture 判定：起點後 24 pt 或 90 ms 決定方向；方向扇區 70°，留 20° 模糊帶；模糊則作輕按並記錄，供調校。

## 3. Desktop

| 動作 | Gamepad | 鍵鼠 |
|---|---|---|
| 移動 | 左桿 | WASD |
| Skill | 右桿方向 | 方向鍵或滑鼠右鍵拖動 |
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

Godot 4.7 的 `InputEvent` 文件沒有 timestamp 欄位；預設每個 process frame 才 flush 一次輸入，`agile_event_flushing` 可在每個 idle 及 physics frame 前 flush（[ProjectSettings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html)），但低 FPS 時多個 physics tick 仍會連續補跑，不能恢復真正時間。離線計算（release 誤差在 ±100 ms 均勻分佈，perfect ±25、good ±66）：

| 判級時間來源 | 30 FPS 判錯 | 60 FPS | 120 FPS | P95 時間誤差 |
|---|---:|---:|---:|---|
| 接收時刻 | 33.5% | 16.7% | 8.3% | 31.7／15.8／7.9 ms |
| 接收時刻減半幀 | 17.0% | 8.5% | 4.2% | 15.8／7.9／4.0 ms |
| 系統時間戳，±1 ms | 1.1% | 1.1% | 1.1% | 1.0 ms |

因此接收時刻不足以支持 ±25 ms 窗口，30 FPS 尤其明顯。
- **Web：** 以 `JavaScriptBridge` 讀 pointer event 的 `timeStamp`；REQUIRES PROTOTYPE。
- **iOS：** 可能需要小型 native plugin 讀 `UITouch.timestamp`，這會是 ADR-002 的例外，須 OD-20 批准；P1-T14 先量度沒有 plugin 的實際誤差。
- 取不到可靠時間戳時，結果標 `t_uncertainty`，相關 gate 為 PENDING；**不可暗中放寬 ±25 ms**。

測試：
1. 注入同一組帶時間戳 release（包括 ±24.9、±25.1、±65.9、±66.1 ms 邊界），以 30、60、120 render FPS 執行；判級必須 100% 相同。
2. 真機以高速攝影對照 ≥ 60 次，`t_event` 誤差 P95 ≤ 4 ms。
3. 120 FPS 只作輸入測試，不代表承諾 120 FPS 畫面。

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
- 特寫：LIVE 期間不切鏡。入樽只作 ≤ 6% FOV punch；入球後死球期才播 ≤ 1.2 秒特寫，可跳過、可關閉。

## 6. Game feel

| 效果 | 規格 | 限制 |
|---|---|---|
| Hit stop | Block 40 ms、入樽 50 ms | 只凍結畫面姿勢，不凍結 input；多人只作本地表現 |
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
