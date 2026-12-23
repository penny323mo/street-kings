# 06 — 動畫規格

狀態：PROPOSED DESIGN｜版本 0.2-R2（R2 修訂，PROPOSED）｜2026-12-22。**這是全項目最高風險項目（RISK-01、RISK-02）。**

## 1. 技術選擇

| 技術 | 結論 | 理由 |
|---|---|---|
| Skeletal animation＋`AnimationTree` | 採用 | 引擎原生；State Machine、BlendSpace、OneShot 可組合 |
| BlendSpace 1D／2D | 採用於 locomotion | 走、跑、滑步、持球移動 |
| Root motion | **部分採用** | 只用於轉身、step-back、上籃、入樽等位移須配合腳步的動作；普通移動由 motor 主導，否則輸入延遲太高 |
| Motion warping | 自製輕量版，採用 | 起跳點對準籃框、接觸點對準對手；Godot 沒有同名內建功能（TECHNICAL ASSUMPTION） |
| IK | 採用 | Godot 4.6 起提供 `TwoBoneIK3D`、`FABRIK3D`、`CCDIK3D` 等（VERIFIED FACT：[4.6 發布頁](https://godotengine.org/releases/4.6/)） |
| Retargeting | 採用 | `SkeletonProfileHumanoid`＋BoneMap，匯入時統一（[官方文件](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html)） |
| Additive、上下身分離 | 採用 | 舉手、看人、疲勞呼吸、受擊；`AnimationNodeBlend2`／`Add2` 加 filter |
| Motion Matching | **v1 不採用** | 需要大量連續 mocap，而籃球持球資料正是缺口；現有插件 [godot-motion-matching](https://github.com/GuilhermeGSousa/godot-motion-matching) 為 GDExtension，最新 release 0.2.1（2025-03），Web 又須特別編譯 extension。P4 後可再研究 |
| 自行動作捕捉 | 採用為補缺方法 | 見 §7 |

## 2. 架構

```mermaid
flowchart LR
  SIM[Simulation 60 Hz<br/>ActionState + phase] --> SEL[Clip Selector]
  SEL --> TREE[AnimationTree<br/>locomotion / action / upper body]
  TREE --> WARP[Motion Warp<br/>root 修正]
  WARP --> MOD[Skeleton Modifiers<br/>1 比例修正 2 Foot IK<br/>3 Hand IK 4 Look-at 5 Spring]
  MOD --> SOCK[Palm sockets]
  SOCK --> VIEW[Ball View]
  CLIPMETA[Clip Metadata<br/>接觸時刻/手位/位移] --> SIM
  CLIPMETA --> SEL
```

### 決定性原則：時序由資料主導，不由播放器主導
- 每個 clip 匯入時產生 `ActionClipData`：長度、release／catch／takeoff／land／rim_contact 時刻、該刻手掌在角色空間的位置、root 位移曲線。
- Simulation 讀 metadata 決定何時 release；**不等待 animation signal**。Animation event 只觸發聲音與特效。
- 因此 headless 模擬不需要載入動畫，低 FPS 或跳幀亦不會漏掉出手。
- 視覺手掌與 metadata 的差距由手 IK 收窄。

### Tree 分層
1. `Locomotion`：BlendSpace2D（速度 × 方向），按「無球／左手持球／右手持球／防守」四組。
2. `Action`：OneShot／StateMachine；全身，帶 root 位移。
3. `Upper`：舉手、要球、傳球上身。
4. `Additive`：重心傾斜、疲勞、受撞。
5. Modifiers。

Cross-fade：移動 6–8f；動作入 3–5f；動作取消 4f；落地 5f。所有 blend 時間以 simulation tick 計。

## 3. 高風險問題與方法

| 問題 | 方法 | 驗收（P1） |
|---|---|---|
| 掌球接觸 | 球彈道對準 metadata 手位，手 IK 修正最後 ≤ 6 cm；手指用 3 個 grip pose 混合 | 四項量度按 `07` §6 定義分開通過；`palm_surface_error` P95 ≤ 2 cm、最大 4 cm |
| 左右交叉 | 出手與接手各用自己的接觸窗；中間為真彈道，可跨越 clip 邊界（`07` §6） | 左→右、右→左各 200 次；其中 ≥ 95% 由指定手成功接住，其餘必須是有記錄原因的 LOOSE；無瞬移 |
| 腳底滑行 | 播放速率配合速度（0.85–1.2）＋腳鎖定 IK | 腳鎖定期間水平滑動 P95 ≤ 3 cm |
| 急停轉向 | 專用 plant-and-cut clip；按入速分兩檔 | 由 5 m/s 停下 ≤ 0.45 s，無腳滑超標 |
| 重心 | `weight_shift` 驅動骨盆側移及軀幹傾斜 additive | 盲測可分辨左／右壓重心 ≥ 80% |
| 起跳落地 | 高度由 motor 拋物線決定，clip 只提供姿勢；手腳以 phase 對應 | 離地及觸地誤差 ≤ 1f |
| 出手瞬間 | release metadata＋手 IK；釋放後手維持 follow-through | `release_gap` P99 ≤ 2 cm，最大 4 cm |
| 入樽觸框 | 起跳時 warp root，使手在 rim_contact 到達框前緣上方；最大水平修正 0.35 m、角度 20° | 手掌至目標 ≤ 5 cm；30 個合法起點全部完成入樽並各計一次 2 分，10 個非法起點不入樽，6 個受封案例轉 LOOSE 且不計分 |
| 上籃 | 起步腳、左右手、板面或直接出手 | 40 個預先標註起點：32 個合法必須完成上籃，零誤差時全部計分；8 個非法必須拒絕或改招 |
| 身高差異 | 骨架比例 0.92–1.10 縮放；接觸點用 IK；三組持球步態（低／中／高） | 1.80 m 及 2.08 m 角色通過相同接觸標準 |
| 碰撞／阻攻 | 單人反應 clip＋additive；不做雙人同步 grapple | 穿透 P95 ≤ 3 cm |
| 中斷 | 每個 action 定義 cancel window 及 exit pose 標籤 | 無 T-pose；`pelvis_residual` ≤ 5 cm／tick |
| 不同 FPS | sim tick 固定、render 內插 | 30／60／120 render FPS 的 sim 事件時序完全相同 |

**骨盆跳動的唯一標準：** `pelvis_residual = |骨盆實際位移 − simulation root 位移|`，單一 tick ≤ **5 cm**。原先 25 cm 的寫法作廢。必須扣除 root 位移，因為 7.0 m/s 衝刺本身每 tick 已移動 11.7 cm，直接量骨盆位移會把正常跑步判錯。

**合法起點清單先凍結後實作：** 上籃 40 個、入樽 46 個案例連同預期結果，在 P1-T12／T13 寫程式前提交；事後不可把失敗的合法案例改標為非法。全部拒絕、全部不計分均為失敗。

**禁止平滑掩蓋：** 動畫 blend 與 IK 只可改善外觀，不可改 simulation 的球位置、release／catch tick 或接觸判斷。數值驗收在關閉 presentation smoothing 的 build 進行。

身高縮放會令同一 clip 的步幅、手高改變，因此**不可**只做 uniform scale；先 retarget，再以 leg／arm 比例調整 IK target。

## 4. 骨架標準
- `SkeletonProfileHumanoid` 命名；身體約 22 骨，手指每手 15 骨（LOD0），面部 12–20 blend shapes（近鏡），頭髮／衣物 spring 8–16 骨。
- LOD0 ≤ 75 骨；LOD1 ≤ 45（手指合併）；LOD2 ≤ 28。
- 額外 sockets：`palm_L/R`、`grip_center`、`foot_plant_L/R`。

## 5. Animation Asset Inventory

「取得」欄：F 免費可用；B 可購買；C 須自捕捉或手 K；P 程序化。數量為 MVP，已計左右鏡像前。難度：低／中／高。

| 類別 | 必要性 | 數量 | 取得 | 難度 | 替代 |
|---|---|---:|---|---|---|
| 無球 idle／走／跑／衝刺 8 方向 | P0 | 14 | F（Quaternius CC0） | 低 | Mixamo（僅原生版，見 `10`） |
| 起步／急停／切入 | P0 | 8 | F＋C | 中 | 程序傾斜＋playback warp |
| 持球 idle／走／跑 | P0 | 8 | F（CMU、Rohr）＋C | **高** | 無球下身＋持球上身分層 |
| 換手、crossover、hesi、behind-back、spin、step-back | P0/P1 | 10 | F 部分＋B＋C | **高** | 先做 crossover、hesi、spin |
| 跳投（定點、急停、fade） | P0 | 5 | F＋B | 中 | 單 clip＋additive 傾斜 |
| 上籃（正、反、左右） | P0 | 5 | F 部分＋C | 高 | 正手＋鏡像 |
| 入樽（單手、雙手） | P0 | 3 | F 部分＋C | **高** | 只做單手定點 |
| 傳球（胸、地、高） | P0 | 5 | F＋B | 中 | 上身層 |
| 接球 | P0 | 4 | P＋C | 中 | 手 IK 伸出 |
| 防守站姿、滑步 | P0 | 8 | F＋B | 中 | 鏡像＋播放速率 |
| Contest、block、steal | P0 | 7 | F 部分＋C | 中 | 上身層＋跳躍 |
| 籃板、box-out | P0 | 5 | C＋B | 高 | 通用跳躍＋手 IK |
| 設擋、受撞、失位 | P1 | 6 | C | 中 | additive 受擊 |
| 慶祝、要球、手勢 | P2 | 8 | F | 低 | — |

### 四級組合

| 級別 | Unique clips（ESTIMATE） | 用途 | 接受的缺陷 |
|---|---:|---|---|
| Minimum Playable（P1） | 18–24 | 證明同步與手感 | 防守、籃板欠缺；步態只有中速 |
| MVP（P2–P5） | 70–95 | 完整 3v3 | 角色之間共用大部分動作 |
| Production（P6–P7） | 160–220 | 位置及體型差異、更多銜接 | 個別簽名動作較少 |
| Premium | 400+ | 角色專屬風格、motion matching 可能性 | 需要付費包或專業捕捉 |

**P1 最小集：** idle×2、走跑混合 4、急停 2、持球 idle／走／跑 3、換手 2、crossover 1、跳投 2、上籃 2（鏡像）、單手入樽 1、落地 2、胸前傳球 1。合計 22。

## 6. 已知素材缺口
公開資料顯示免費籃球動作確實存在，但有四個缺口：
1. 動作包一般**沒有可用的球軌跡**或左右手接觸標記。
2. 不同來源的演員、步幅、姿勢風格不一致，混合後似拼湊。
3. 銜接動作（plant、收球、由運球入投籃）最少，而它們最影響流暢度。
4. 授權：Mixamo 在 Web 發行的合規性未能確定。

因此「下載齊動作包」不是解決方案；P1 的重點是證明**清理與同步流程**，而不是收集 clip。

## 7. 補缺流程
1. 先用 CC0／明確可商用素材建立骨幹。
2. 缺動作：Owner 或朋友以手機拍攝 → markerless mocap → Blender 清理。Rokoko 免費方案每月只有約 30 秒影片處理並可輸出 FBX（搜尋摘要，條款 UNVERIFIED）；付費工具須先核實商用條款及批准支出。
3. 拍攝建議：60 fps、兩個角度、地面膠紙標記、真球；每動作 3 次。須取得表演者書面同意。
4. Blender 清理：足部固定、骨盆去抖、姿勢誇張、手指 pose、標記接觸時刻。
5. 匯入時自動檢查：命名、長度、loop、腳滑、手位、metadata 完整。

### 7.1 自動化工具範圍（PROPOSED，首先在 CP-1 驗證）
全部以 Blender 內建 Python（`bpy`）背景執行，不需要額外 addon；Blender 安裝仍待 OD-10。

| 工具 | 可以自動做 | 不能取代的人手判斷 |
|---|---|---|
| Bone mapping | 按名稱及階層配對到標準骨架，列出未配對骨 | 首次確認每個來源的 mapping |
| Batch retargeting | 批次套用、烘焙、匯出 GLB | 肩、手腕扭曲是否可接受 |
| Contact marker extraction | 由腳速度／高度及手球距離建議接觸 frame | 沒有球軌跡的 clip 要人確認 release、catch |
| IK correction | 腳鎖定、手腕對準目標，限制 ≤ 6 cm | 修正後姿勢是否僵硬 |
| Foot sliding detection | 每次著地的水平位移，對 3 cm 標準 | 刻意滑步的例外 |
| Ball-hand distance | 代理球沿 `07` §6 彈道，逐格量掌球距離 | 手指包球是否自然 |
| Multi-angle preview | 前、側、上、鏡頭角度的固定預覽片 | 審美 |
| Frame-by-frame issue report | 列出超標 frame、數值及截圖；修改前後對比 | 決定是否要重做動作 |

清理規則：工具只可寫入新檔，不可覆蓋原始素材；每次輸出記錄腳本版本及參數。數值通過**不等於**視覺通過，最後由 Owner 審片。

單一核心 clip 的清理成本估計 1.5–5 小時（ESTIMATE，包括人手檢視與返工），故 P1 的 22 個 clips 合計約 **33–110 小時**；這是整個項目的主要人力瓶頸。首批六個 clip（持球走、換手、crossover、跳投、上籃、入樽）作為 CP-1 自動化試驗，逐個計時，其後以實測重估（`13` §8.1）。AI agent 可以寫 Blender 腳本、檢查數值、標記接觸點，但**不可**自行宣稱動作自然，必須由人看影片及真機判斷。

## 8. Stop／Pivot 條件
P1 結束時，若掌球接觸、腳滑或入樽任何一項兩輪修正後仍不達標，或 Owner 對自然程度評分中位數 < 3/5：
- Pivot A：鏡頭拉遠、球員尺寸變細、減少手指特寫，保留 3D。
- Pivot B：購買一致性高的付費動作包（見 `10`）。
- Pivot C：動作風格改為高 pose、低 inbetween 的動漫式定格動作（12–15 fps 姿勢更新），把限制轉成風格。

## 實作結果（1.0.0-rc.1，取代早前估算）

**做法（ADR-013）：** CMU 原始動作 → `fbx_to_npz.py` → `bake_anim.py` 自動 retarget、切段、去滑步、標記（plant、takeoff、release、land）→ 24 段、共 32 秒 → `animator.gd` 在執行時按模擬事件扭曲時間、混合、釘腳及 IK 觸球。模擬不讀動畫，所以判定不受畫面影響。

### 六個試行動作
| 動作 | 來源 | 做法 | 人手逐格修正 |
|---|---|---|---|
| 定點運球 | `low`／`ready`＋IK | 手跟隨模擬的球 | 0 |
| 跑動運球 | `jog`、`run`＋IK | 同上 | 0 |
| 換手 | 上層 IK | 球的路徑由模擬決定 | 0 |
| 跳投 | CMU 124_05 | 時間扭曲對準出手 tick | 0 |
| 上籃 | CMU 124_06 | 同上，加 release 補償 | 0 |
| 入樽 | **沒有入樽動捕**：用上籃片段加雙手／單手觸框 IK | 掛框 10–16 ticks | 0 |

- **自動化時間：** Git 時間顯示角色、retarget、animator 第一版在 14 分鐘內完成（10:48 → 11:02）；其後的缺陷修正分散在同日各次提交，沒有獨立計時，所以不提供總數。Owner 清理時間：0。
- **自動檢查找到並修正的缺陷：** 腳滑、腳沉、運球手離球、假動作及轉身動作過急、入樽時球在一格內移動半米、開始運球時球橫移 34 cm、IK 接手時手肘跳動、單手入樽時手腕穿過肩膀、起跳前後腳被釘住。
- **一次錯誤做法，已撤回：** 開發期間曾把假動作歸入較寬鬆的 233 mm 組別而令測試通過，違反「不可放寬標準」；其後還原門檻並改善動作本身。現時只有傳球、接球、封阻、落地用 233 mm（手腕約 14 m/s），其餘一律 170 mm。
- **身體起伏（CR-022）：** 地面動作臀部每格移動 P95 ≤ 25 mm，起跳、落地、傳球 ≤ 60 mm；防守中 0.2 秒內下沉再升起超過 6 cm 的時間 ≤ 1%。

### 已知限制
- 入樽、換手、背後運球沒有專屬動捕，靠 IK 完成；近看不及專業籃球動捕自然。
- 手指只有整體開合，沒有逐指動作；布料是蒙皮，不是物理模擬；面部只有幾格表情（平常、開心、失落），沒有眨眼或口型。
- P99 及最大值仍有少量快速動作（例如落地 P99 約 250 mm／tick），P95 全部合格。
- 沒有真人評分；「自然」是作者自己看截圖及影片的判斷。

## 人體關節範圍（CR-027）
畫面上的每個姿勢最後都經過 `presentation/joints.gd`。`tests/anatomy.py` 量度的上限如下；一種姿勢最多 1% 的畫面可以超出 5°（穿透為 1–2 cm），不足 300 幀的罕見動作為 3%。

| 關節 | 範圍 |
|---|---|
| 手肘屈曲 | 0–150° |
| 肩：上臂向後／舉起時向後／橫過胸前 | 60°／25°／45° |
| 肩：內轉／外轉 | 100°／95° |
| 前臂轉動；手腕轉動／上下／左右 | 100°；60°／80°／40° |
| 膝屈曲 | 0–150° |
| 髖：前屈／後伸／外展／內收 | 130°／35°／55°／35° |
| 髖：內轉／外轉 | 50°／60° |
| 腳踝：向上／向下；腳掌向內／向外 | 40°／60°；35°／45° |
| 腰：向前／向後／側彎／扭轉 | 75°／30°／35°／50° |
| 頸：彎／轉 | 60°／80° |
| 拿著的球陷入軀幹 | 6 cm |
| 手臂在軀幹內／手在頭內／兩小腿重疊 | 2 cm／1 cm／2 cm |

範圍由作者按常用關節活動度加運動餘量選定，未經專家覆核。
