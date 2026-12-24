# Amendment 004 — 街頭足球、自由模式與兩軌並行（SK-FB-001）

2026-12-24 由 Owner 發出，補充 Amendment 002 和 003，不減少其授權。

## Owner 同日親自寫的要求（優先於下面的附文）
> 發現運球就算反方向轉向都仍然用死慣用手 非常奇怪
>
> 原用我想要既澳門真實街場
> 加入一個自由模式 參考nba2k個個my career mode... 揀角色 之後可以喺籃足球場之間自由探索
> 用類似瑪利奧關卡選擇方式 去揀邊個區域既街場
> 多agent方式平行進行兩軌推進
> 繼續不斷自行升級及執行計劃

## 執行上的理解
- 籃球和足球兩軌並行；籃球的改善不因足球而停。
- 所有場地沿用澳門真實街場作藍本；參考照片只供觀察，不入庫、不入遊戲。
- 「參考」NBA 2K 的 MyCAREER 和瑪利奧的關卡地圖，只取玩法結構，不使用其名稱、角色、美術、音樂或介面。
- 足球未達可玩及回歸標準之前，不覆蓋現有試玩入口；足球試玩用獨立網址。
- 不改變 Amendment 002 的限制：不付費、不公開發行、不改 repo 可見度、不作 daemon／cron。

## 附文（Owner 貼上的原文，一字不改）

    # STREET KINGS — AUTONOMOUS DEVELOPMENT AMENDMENT
    # SK-FB-001 — STREET FOOTBALL EXPANSION
    # Spec-Driven Development / Continuous Autonomous Execution
    # Existing baseline: v1.0.0-rc.27 or newer

    本指令為現有 Street Kings 項目的正式擴展授權，補充現有 Amendment 002、進度匯報指令及其他仍然有效的 Owner 指令。

    立即納入現有自主開發流程，毋須等待另外批准。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    01. OWNER PRODUCT DIRECTION
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    Owner 對現有街頭籃球版本的滿意程度約為預期的 70–80%。

    這是主觀品質評價，不代表工程完成百分比，亦不代表已經正式驗收。

    現決定將 Street Kings 擴展為同一款遊戲內包含多種街頭運動的完整作品。

    目前正式授權兩種運動：

    1. STREET BASKETBALL — 街頭籃球
    2. STREET FOOTBALL — 街頭足球

    兩種運動必須存在於同一個遊戲、同一個 Godot project、同一套角色世界觀及同一個產品品牌內。

    保留 Street Kings 名稱。

    不建立另一個獨立遊戲。
    不重新開始現有項目。
    不刪除、不取代、不降低現有籃球玩法及品質。
    不因加入足球而停止籃球尚未完成的改善工作。

    長遠架構應容許未來加入其他街頭運動，但本次只實作籃球及足球，避免過度設計。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    02. AUTONOMOUS EXECUTION AUTHORITY
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    Owner 正式授權你自行完成本次擴展的：

    - 現有工程審核
    - 產品設計
    - SDD
    - GDD
    - 技術架構
    - 美術方向
    - 遊戲數值
    - 動作設計
    - 球體物理
    - AI 設計
    - UI/UX
    - 程式實作
    - 測試及修正
    - 效能優化
    - 平衡調整
    - GitHub 同步
    - 現有授權範圍內的版本發布
    - 最終品質審核

    所有正常技術及設計決定由你自行處理。

    先完成必要規格，再直接進入實作。

    禁止完成一份計劃後停止等待 Owner 審核。
    禁止每完成一個 Phase 就要求 Owner 決定是否繼續。
    禁止因為普通技術問題、設計分歧、測試失敗而結束工作。
    禁止將可以自行研究及解決的問題交回 Owner。

    遇到問題時：

    重現 → 分析根因 → 選擇方案 → 實作 → 驗證 → 修正 → 繼續。

    需要改變原有設計時，自行記錄 ADR 或 Change Request 並執行。

    只有涉及未獲授權的付款、法律承諾、帳戶身份驗證、不可逆資料破壞、超出現有發布權限，或確實需要實體裝置操作的事項，才列為外部依賴。

    即使存在外部依賴，仍須繼續其他可以完成的工作。

    沿用現有自主執行授權、安全界線、模型要求及進度匯報制度。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    03. CURRENT BASELINE PROTECTION
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    開始前讀取實際最新工程狀態，包括：

    - AGENTS.md
    - CLAUDE.md（如存在）
    - state/current.md
    - state/next-actions.md
    - state/autonomous-execution.md
    - state/known-issues.md
    - state/progress.json
    - 最新 SDD、GDD、ADR、CR
    - docs/23-VERIFICATION-STATUS.md
    - 最新 Git HEAD、branches、tags、工作樹及部署狀態

    Owner 最後確認版本為 v1.0.0-rc.27。

    如實際版本更新，以真正最新版本及尚未提交的有效進度為準。

    不得退回 rc.27 覆蓋新工作。

    保護現有籃球版本：

    1. 建立可還原的 baseline checkpoint。
    2. 保存現有測試、效能、畫面及存檔相容性基準。
    3. 建立獨立 feature branch 或適當的隔離工作區。
    4. 足球功能在未成熟前使用 feature flag 隔離。
    5. 保留現有可玩的籃球版本。
    6. 建立可驗證的 rollback 路徑。
    7. 不得覆蓋現有未提交工作。
    8. 不得因足球擴展而破壞現有公開試玩版。

    現有 rc.27 相關工作仍然需要繼續，包括：

    - AI、難度及平衡重新量度
    - KI-79 假投籃及滑腳
    - KI-80 滑步及跑步轉換
    - 手腳接觸及動畫自然度
    - Web 效能
    - 其他未完成品質改善

    自行安排優先次序及並行工作。

    完成正在進行的關鍵工作後，立即展開足球開發。
    不需要等待籃球達到 100% 才開始足球。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    04. SPEC-DRIVEN DEVELOPMENT
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    建立足球擴展規格，納入現有文件及追蹤制度。

    至少覆蓋：

    - Product vision
    - Gameplay design
    - Sport selection
    - Shared architecture
    - Football rules
    - Player movement
    - Football physics
    - Ball possession
    - Skill moves
    - Passing
    - Shooting
    - Defending
    - AI and tactics
    - Character attributes
    - Animation requirements
    - Camera
    - Mobile controls
    - Art direction
    - Stadium design
    - Career and progression
    - Save migration
    - Performance budgets
    - Regression testing
    - Release and rollback

    使用獨立需求編號，例如：

    FB-CORE
    FB-PHYS
    FB-CTRL
    FB-AI
    FB-ANIM
    FB-CHAR
    FB-STAGE
    FB-UI
    FB-PERF
    FB-TEST

    每項重要需求須具備：

    - 功能定義
    - 設計目的
    - 依賴
    - 驗收條件
    - 測試方法
    - 驗證證據
    - 當前狀態

    沿用現有文件管理方法，避免無必要地重寫整套原有規格。

    規格做到足夠支持下一輪實作便立即開發，其餘細節可以隨實測持續完善。

    禁止長時間停留於純文件工作。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    05. SHARED GAME ARCHITECTURE
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    先審核現有程式架構，特別是：

    game/app/
    game/ai/
    game/control/
    game/data/
    game/presentation/
    game/sim/
    game/ui/

    評估現有：

    MatchRunner
    MatchSim
    AIDirector
    PlayerInput
    SaveGame
    Career
    Replay
    Roster
    Animator
    CharModel
    Footwork
    Gait
    MatchView
    Stage
    TouchControls
    AutoQuality

    按實際依賴設計合理的運動分離結構。

    優先共用：

    - Application shell
    - Main menu
    - Character identity
    - Character models
    - Skeleton and rig
    - Customisation
    - Clothing and cosmetics
    - General locomotion
    - Rendering
    - UI components
    - Settings
    - Localisation
    - Input infrastructure
    - Save infrastructure
    - Replay infrastructure
    - Performance monitoring
    - Quality settings
    - Build pipeline
    - Deployment pipeline

    足球獨立處理：

    - Match rules
    - Football simulation
    - Football physics
    - Possession
    - Football AI
    - Football animation states
    - Football-specific controls
    - Football camera
    - Goals and scoring
    - Football attributes
    - Football career statistics

    建議使用 Sport ID 及清晰的 mode boundary 管理。

    不得將籃球程式大量加入零散的 football if/else，導致維護困難。

    亦不得為追求抽象架構而全面重寫目前已經運作良好的籃球系統。

    只在確定存在實際共用需求時抽取共用模組。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    06. MAIN MENU AND PRODUCT EXPERIENCE
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    重新設計主入口，提升整體產品感。

    Street Kings

    - Street Basketball
    - Street Football
    - My Player
    - Customisation
    - Career
    - Records
    - Training
    - Settings

    實際排列及視覺由你自行設計。

    運動選擇頁需要具備：

    - 籃球及足球各自的主題畫面
    - 原創角色動態展示
    - 清晰的視覺身份
    - 流暢轉場
    - iPhone 橫向操作
    - 繁體中文及現有語言支援
    - 記住上次使用的運動
    - 快速返回上次模式
    - 避免增加不必要的操作步驟

    足球未完成時，保留原有籃球入口及使用體驗。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    07. STREET FOOTBALL — CORE GAMEPLAY
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    核心玩法為高節奏、技術導向、具有動漫街頭風格的 3v3 小型足球。

    主要模式：

    - 3v3 Quick Match
    - 3v3 Career
    - Training
    - Free Practice
    - Skill Challenge
    - Shooting Challenge
    - 1v1 技術對決

    優先完成完整 3v3 玩法，再逐步加入其他模式。

    預設比賽：

    - 玩家控制一名角色
    - 兩名 AI 隊友
    - 三名 AI 對手
    - 小型硬地足球場
    - 兩邊小型龍門
    - 無固定守門員
    - 最後一名防守球員動態補位
    - 不設越位
    - 主要採用鐵籠及反彈牆
    - 3 分鐘或先入 5 球
    - 平手進入限時黃金入球
    - 黃金入球仍未分勝負時採用合理決勝方式

    以上為初始設計方向，可按實際測試自行調整。

    必須處理完整比賽流程：

    - 選人
    - 組隊
    - 選場
    - 開球
    - 控球
    - 攻防轉換
    - 入球
    - 重新開球
    - 計時
    - 完場
    - 決勝
    - 結算
    - 數據
    - 重賽
    - 返回主選單

    禁止只完成練習場或射門示範便當作完整足球模式。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    08. FOOTBALL PHYSICS
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    建立專屬足球物理模型。

    需要支援：

    - 滾動
    - 地面摩擦
    - 空氣阻力
    - 重力
    - 彈跳
    - 球體旋轉
    - 側旋
    - 上旋
    - 下旋
    - 曲線射門
    - 地面傳球
    - 高空傳球
    - 挑射
    - 牆壁反彈
    - 龍門柱反彈
    - 橫楣反彈
    - 球網反應
    - 人體碰撞
    - 射門折射
    - 自由球爭奪

    使用穩定的固定模擬時間步長及適合高速足球的連續碰撞處理。

    確保不同 render FPS 下的比賽結果保持合理一致。

    入球判定必須驗證：

    - 整個足球越過門線
    - 位於兩條門柱之間
    - 位於橫楣以下
    - 正確處理門柱、橫楣及門線碰撞順序
    - 每次入球只計算一次
    - 不會從球網外側穿入誤計
    - 不會因高速射門穿透
    - 正確處理烏龍球
    - 正確處理最後一刻射門
    - 正確處理球門內反彈及重新開球

    建立正例、反例、邊界案例及隨機測試。

    不得沿用不適合足球的籃球入球判定。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    09. BALL CONTROL AND DRIBBLING
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    足球控球手感屬最高優先級。

    足球必須具備獨立位置、速度及自由狀態。

    禁止將足球永久固定在角色腳上。
    禁止角色轉向時足球同步瞬移。
    禁止不可解釋的吸球及自動搶球。

    實作：

    - 左右腳交替觸球
    - 慢速盤球
    - 正常盤球
    - 高速推進
    - 大步推球
    - 急停
    - 急轉
    - 護球
    - 背身護球
    - 第一腳停球
    - 順勢接球
    - 接球失誤
    - 高速控球風險
    - 身體平衡
    - 雙方爭球
    - Loose ball
    - 腳步與足球實際接觸同步

    控球能力、速度、體力、來球角度及防守壓力必須影響結果。

    快速盤球應增加被截球的風險。

    好的玩家需要能夠透過技術及操作創造空間。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    10. SKILL MOVES
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    建立具有街頭足球特色的技巧系統。

    至少涵蓋以下方向：

    - Step Over 踩單車
    - Double Step Over 連續踩單車
    - Scissors 剪刀腳假動作
    - Body Feint 身體假動作
    - Ball Roll 拉球
    - Drag Back 後拉球
    - Roulette 馬賽迴旋
    - Elastico 牛尾巴
    - Reverse Elastico 反牛尾巴
    - Nutmeg 穿襠
    - Rainbow Flick 彩虹過人
    - Heel Flick 腳後跟挑球
    - Fake Shot 假射
    - Fake Pass 假傳
    - Stop and Go 急停加速
    - Directional Cut 變向突破

    每項技巧都需要定義：

    - 輸入方式
    - 使用條件
    - 啟動時間
    - 足球運動軌跡
    - 身體及腳部動畫
    - 有效方向
    - 體力消耗
    - 被破解方式
    - 失敗條件
    - Recovery 時間
    - AI 使用條件

    避免無敵動作、無限連招及固定必勝套路。

    穿襠需要真正存在可通過的空間及合理的防守姿勢。

    技巧成功應取決於時機、距離、方向及對手行動。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    11. PASSING AND TEAM PLAY
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    實作：

    - 短傳
    - 長傳
    - 直線傳球
    - Through Ball 直塞
    - Lofted Pass 高空傳球
    - One-touch Pass 一腳傳球
    - Backheel Pass 腳後跟傳球
    - Wall Pass 借牆反彈
    - Give and Go 二過一
    - Cross 傳中
    - Cutback 倒三角回傳
    - 無球跑動
    - 主動要求傳球
    - 預判隊友走位

    傳球目標選擇必須考慮：

    - 玩家方向
    - 角色朝向
    - 隊友距離
    - 隊友移動方向
    - 空間
    - 防守球員
    - 攔截路徑
    - 牆壁反彈

    傳球輔助不可直接令足球穿過防守球員。

    鼓勵團隊合作，避免玩家單人帶球便能解決所有比賽。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    12. SHOOTING AND FINISHING
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    實作多種射門：

    - 普通射門
    - 大力射門
    - 低射
    - 推射
    - 弧線射門
    - 香蕉波
    - Outside Foot Shot 外腳背射門
    - Chip Shot 挑射
    - First-time Shot 直接射門
    - Volley 窩利
    - Half Volley 半窩利
    - Header 頭槌
    - Bicycle Kick 倒掛金鈎
    - Backheel Shot 腳後跟射門

    射門結果需要受到：

    - 方向
    - 蓄力
    - 出腳時機
    - 慣用腳
    - 非慣用腳
    - 身體朝向
    - 跑動速度
    - 平衡
    - 足球高度
    - 足球速度
    - 防守壓力
    - 射門能力
    - 體力

    等因素影響。

    禁止所有射門自動瞄準。
    禁止直接預定入球結果。
    禁止以動畫強行跳過物理判定。

    射門需要有足夠力度感、接觸感、球網反應及入球滿足感。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    13. DEFENDING
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    實作：

    - 跟防
    - 盯人
    - 封鎖路線
    - 主動迫搶
    - 站立搶球
    - 伸腳截球
    - 攔截傳球
    - 身體卡位
    - 封堵射門
    - 滑鏟
    - 補位
    - 協防
    - 最後防線
    - 攻守轉換
    - 搶球失敗後的恢復動作

    防守需要判斷距離、角度、時機及重心。

    禁止磁吸式搶球。
    禁止 AI 隔住身體直接取得足球。
    禁止防守球員瞬移追上進攻者。
    禁止滑鏟可以連續無限使用。

    自行設計適合街頭足球的犯規、重開球及防止惡意玩法規則。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    14. FOOTBALL AI AND TACTICS
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    建立足球專用 AI。

    AI 必須理解：

    - 球權
    - 空間
    - 傳球線
    - 射門角度
    - 防守威脅
    - 球門位置
    - 牆壁反彈
    - 隊友意圖
    - 攻守平衡
    - 比賽剩餘時間
    - 比分形勢

    進攻行為包括：

    - 三角站位
    - 拉開空間
    - 斜線跑動
    - 套邊
    - 反跑
    - 二過一
    - 後上支援
    - 門前包抄
    - 製造射門角度
    - 利用反彈牆
    - 快速反擊

    防守行為包括：

    - 第一人施壓
    - 第二人封鎖傳球
    - 第三人保護球門
    - 區域防守
    - 盯人
    - 換防
    - 協防
    - 回追
    - 動態最後防線

    避免：

    - 六名球員全部追住足球
    - 隊友長期站立不動
    - 三名防守球員同時撲向持球者
    - 無限橫傳
    - 長時間困在角落
    - 永久留人堵門
    - 明顯可以射門但不射
    - AI 預知玩家輸入
    - AI 使用超越角色能力的速度

    提供多個難度及戰術風格。

    高難度主要透過更好的判斷、預判、合作、時機及技術提升。

    必須有 AI vs AI 自動化模擬、情境測試及平衡報告。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    15. CHARACTER SYSTEM
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    優先沿用現有 Street Kings 原創角色。

    同一角色可以參與兩種運動。

    共用：

    - 身份
    - 外貌
    - 臉型
    - 髮型
    - 身高
    - 體型
    - 服裝收藏
    - 世界觀
    - 性格
    - 基本角色設定

    足球專屬能力：

    - Pace
    - Acceleration
    - Agility
    - Balance
    - Strength
    - Stamina
    - Ball Control
    - Dribbling
    - Passing
    - Vision
    - Shooting
    - Finishing
    - Curve
    - Tackling
    - Interception
    - Weak Foot
    - Skill Technique

    按現有角色性格及身體特質設計足球定位。

    提供不同類型：

    - 技術型盤球手
    - 速度型突破手
    - 重炮射手
    - 組織核心
    - 防守專家
    - 全能型球員

    每名主要角色必須具備鮮明的足球玩法差異及原創招牌動作。

    保留籃球與足球獨立的能力平衡。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    16. SIGNATURE SKILLS AND STREET STYLE
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    研究如何將現有 Hype、Ult、角色特技等概念合理延伸至足球。

    足球可透過以下行為增加氣勢：

    - 成功過人
    - 穿襠
    - 連續技術動作
    - 精準助攻
    - 二過一
    - 關鍵攔截
    - 門線解圍
    - 華麗射門
    - 逆轉入球

    建立原創角色專屬足球招牌技。

    例如：

    - 高速雙重變向
    - 連續穿襠突破
    - 大幅度弧線射門
    - 瞬間反向拉球
    - 空中倒掛射門
    - 反彈牆配合射門
    - 極限門線封堵

    允許動漫化視覺效果：

    - 動態特寫
    - 速度線
    - 衝擊效果
    - 短暫慢動作
    - 原創角色表情
    - 特殊運鏡
    - 球體軌跡效果

    保持公平、可防守及可打斷。

    禁止按一個按鈕就保證入球。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    17. ANIMATION QUALITY — CRITICAL
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    現有籃球 rc.27 已進入改善手腳及球體接觸的階段。

    足球動畫不得倒退至早期低品質水平。

    必須重點處理：

    - 腳掌落地
    - 腳底鎖定
    - 重心轉移
    - 骨盆旋轉
    - 身體前傾
    - 支撐腳
    - 擺腿
    - 腳與足球接觸
    - 踢球後的隨動
    - 左右腳切換
    - 急停
    - 轉身
    - 變向
    - 身體碰撞
    - 跌倒及起身
    - 跳躍及落地
    - 比賽慶祝動作

    建立足球專用動畫狀態及過渡。

    角色的腳必須真正接近足球才產生相應觸球效果。

    禁止：

    - 滑腳
    - 飄浮
    - 腳部穿球
    - 腳部穿地
    - 瞬間轉身
    - 不自然扭曲
    - 身體僵硬
    - 踢球時足球已經飛走
    - 足球移動但腳完全沒有反應
    - 所有角色使用完全相同的機械動作

    逐格檢查主要技巧及射門動作。

    建立接觸誤差、支撐腳滑移、關節速度及動畫連續性的可量度測試。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    18. FOOTBALL STADIUM AND ART DIRECTION
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    保持現有 Street Kings 原創動漫世界觀。

    建立高完成度的澳門街頭足球場景。

    優先方向：

    1. 澳門舊區鐵籠足球場
    2. 城市屋頂足球場
    3. 海旁夜景足球場

    優先完成一個具代表性的精品主場，再擴展其他球場。

    場景元素包括：

    - 真實比例硬地球場
    - 磨損地面
    - 球場標線
    - 金屬圍網
    - 龍門柱
    - 有反應的球網
    - 夜間射燈
    - 城市天際線
    - 澳門特色建築
    - 原創街頭塗鴉
    - 場邊設施
    - 觀眾及街頭生活細節
    - 場景陰影
    - 接觸陰影
    - 適當材質及紋理
    - 日夜氛圍差異

    近鏡需要有細節，正常比賽視角亦需要清晰易讀。

    避免空白場地、純色地板、過度簡陋建築及沒有材質的幾何方塊。

    在 iPhone 效能預算內追求最高可行視覺品質。

    所有素材必須使用原創或有適當授權的內容。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    19. CAMERA
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    足球使用專屬鏡頭設計。

    主要方向：

    - 略高的斜向第三人稱球場視角
    - 同時兼顧玩家、足球、隊友及進攻方向
    - 動態縮放
    - 預留前方空間
    - 長傳時平順追蹤
    - 攻守轉換時避免突然旋轉
    - 防止鐵籠及建築遮擋
    - 射門及入球的適量特寫
    - 精彩重播

    避免：

    - 足球離開畫面過久
    - 鏡頭過近無法觀察隊友
    - 鏡頭過遠角色太細
    - 頻繁搖晃
    - 突然翻轉操作方向
    - 過多特寫干擾比賽

    以實際 iPhone 橫向畫面測試為核心。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    20. MOBILE CONTROLS
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    iPhone 橫向操作為主要設計目標。

    沿用現有虛擬搖桿及觸控基礎設施中已驗證的部分。

    建議進攻操作：

    左側：
    - 移動搖桿

    右側：
    - PASS
    - SHOOT
    - SKILL
    - SPRINT

    防守時按鈕動態切換：

    - PRESS
    - TACKLE
    - BLOCK
    - SPRINT

    研究加入：

    - 點按
    - 長按
    - 滑動方向
    - 技巧組合
    - 多點觸控
    - 蓄力
    - 情境操作
    - 無球指令
    - 要求傳球

    按鈕大小及位置支援調整。

    保留進階技巧深度，同時確保新玩家可以快速上手。

    避免過多按鈕、手指遮擋、誤觸及不合理的輸入延遲。

    需要同時支援現有桌面測試操作方式。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    21. CAREER AND PROGRESSION
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    建立同一 Street Kings 世界觀下的雙運動發展。

    玩家可使用同一角色參與籃球及足球。

    足球生涯包括：

    - 地區街頭聯賽
    - 球隊挑戰
    - 角色對決
    - 技巧訓練
    - 足球專屬能力發展
    - 球場解鎖
    - 角色服裝
    - 特殊挑戰
    - 賽季紀錄

    足球數據至少包括：

    - Matches
    - Wins
    - Goals
    - Assists
    - Shots
    - Shots on Target
    - Passes
    - Pass Accuracy
    - Successful Dribbles
    - Nutmegs
    - Tackles
    - Interceptions
    - Blocks
    - Possession
    - MVP

    避免足球數據污染原有籃球紀錄。

    不加入付費系統、抽卡、真錢交易及線上多人服務。

    優先確保完全沒有獎勵時，比賽本身仍然好玩。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    22. SAVE COMPATIBILITY
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    現有玩家存檔必須受保護。

    檢查現有 SaveGame 的實際版本及結構。

    設計向後相容的存檔升級。

    必須保留：

    - 原有角色
    - 原有籃球能力
    - 原有生涯
    - 原有紀錄
    - 原有服裝
    - 原有設定
    - 原有操作配置
    - 原有語言選擇

    加入：

    - Football player data
    - Football career
    - Football records
    - Football settings
    - Last selected sport

    建立：

    - Migration tests
    - Backup tests
    - Corrupted save recovery
    - Repeated migration tests
    - Basketball to football switching tests
    - Rollback compatibility tests

    禁止直接清空舊存檔來解決相容性問題。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    23. PERFORMANCE AND DELIVERY
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    沿用現有平台及效能標準。

    重點平台：

    - iPhone
    - iOS Safari
    - Native iOS
    - macOS
    - Web

    維持現有原生 60 FPS 目標。

    保留原有 Web 效能驗收標準。

    新增足球後需要量度：

    - 啟動時間
    - 籃球載入時間
    - 足球載入時間
    - 記憶體
    - CPU
    - GPU
    - Frame pacing
    - Draw calls
    - Animation cost
    - AI cost
    - Physics cost
    - Build size
    - Browser cache
    - 裝置發熱風險

    優先採用按需載入足球資源。

    避免玩家只玩籃球時仍然需要載入全部足球模型、場景及動畫。

    不得為達標而默默降低原有籃球品質或修改驗收門檻。

    沒有真機數據時如實標記未驗證，繼續其他工程工作。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    24. IMPLEMENTATION ROADMAP
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    自行建立詳細任務依賴及執行次序。

    建議採用：

    FB0 — Existing Architecture Audit
    FB1 — Shared Infrastructure and Sport Selection
    FB2 — Football Pitch and Physics
    FB3 — Movement and Ball Control
    FB4 — Passing, Shooting and Defending
    FB5 — Complete 3v3 AI Match
    FB6 — Skill Moves and Character Identity
    FB7 — Animation and Visual Quality
    FB8 — Stadiums and Presentation
    FB9 — Career, Records and Progression
    FB10 — Balance and Performance
    FB11 — Regression and Release Candidate
    FB12 — Final Polish and Delivery

    最優先的實際成果為：

    FIRST PLAYABLE FOOTBALL MATCH

    必須盡早提供一場真正可以由開球玩到完場的 3v3 足球比賽。

    至少包括：

    - 六名可辨識角色
    - 玩家操作
    - AI 隊友及對手
    - 足球場
    - 兩個龍門
    - 盤球
    - 傳球
    - 射門
    - 防守
    - 入球
    - 計時
    - 結算
    - 重賽

    完成 First Playable 後直接持續改善及擴展。

    First Playable 不代表最終交付。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    25. QUALITY ASSURANCE
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    建立足球及跨運動自動化測試。

    必須包含：

    - Physics tests
    - Goal detection
    - Ball ownership
    - Collision
    - Passing
    - Shooting
    - Tackling
    - Skill move transitions
    - AI positioning
    - AI vs AI matches
    - Difficulty progression
    - Match lifecycle
    - Save migration
    - Replay compatibility
    - Sport switching
    - UI navigation
    - Mobile controls
    - Browser loading
    - Basketball regression

    測試 AI 是否存在：

    - 永久控球
    - 無限傳波
    - 固定必勝套路
    - 開球直接射入的濫用
    - 無限制借牆得分
    - 永久堵門
    - 無限滑鏟
    - 不合理的高速反應
    - 比賽長時間停滯
    - 控球權頻繁異常切換

    比較足球加入前後的籃球表現。

    不得因足球開發而破壞籃球原有版本。

    不可只依靠 unit tests 判斷遊戲品質。

    必須實際執行遊戲、檢查畫面、觀察動作、檢查比賽流程及分析體驗。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    26. CONTINUOUS PROGRESS REPORTING
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    沿用現有定時匯報制度。

    執行期間：

    - 每約 30 分鐘提供一次簡短進度。
    - 每約 2 小時提供一次較完整的工程報告。
    - 完成重大功能時主動匯報。
    - 有可視成果時提供真實遊戲截圖。
    - 動畫及玩法改善時盡量提供短片或連續畫面。
    - 美術修改提供改前及改後比較。
    - 每日澳門時間 22:00 在執行環境容許時提供每日總結。

    每次報告分開列出：

    STREET BASKETBALL
    STREET FOOTBALL
    SHARED SYSTEMS

    包括：

    - 已完成
    - 正在進行
    - 下一步
    - 已發現問題
    - 已自行解決問題
    - 測試結果
    - 可玩版本
    - 最新 Git commit
    - 實際可驗證證據

    不要以文件數量、程式碼行數或主觀百分比代替遊戲實際完成程度。

    匯報後立即繼續工作。

    匯報不代表停止。
    匯報不代表要求批准。
    匯報不代表交回控制權。

    不建立額外常駐 daemon 或 cron。

    保持現有狀態檔、checkpoint 及 session handoff 更新，以便 context 壓縮或重新接手後繼續。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    27. RELEASE MANAGEMENT
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    保留現有 GitHub repository、外置 SSD 目錄及現有發布基礎設施。

    不建立第二個獨立 repo。

    建議版本策略：

    - v1.0.x 持續籃球品質改善
    - v1.1.0-alpha.x 足球開發版本
    - v1.1.0-beta.x 雙運動整合測試
    - v1.1.0-rc.x 完整候選版本
    - v1.1.0 雙運動正式版本

    可按現有專案實際版本管理方式調整。

    在現有授權範圍內建立隔離的足球試玩版本，保留穩定籃球版本供 Owner 使用。

    足球未達可玩及回歸測試要求之前，不得覆蓋現有穩定試玩入口。

    不得自行改變 GitHub repository visibility、付費方案或擴大既有對外發布權限。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    28. DEFINITION OF DONE
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    本次擴展只有在以下條件達成後才可視為工程交付完成：

    1. 同一款 Street Kings 內可選擇籃球及足球。
    2. 原有籃球完整功能及存檔得到保留。
    3. 足球可以完成完整 3v3 比賽。
    4. 足球具備獨立而成熟的玩法。
    5. 角色具備合理的足球動作及技術差異。
    6. AI 能夠合作、進攻、防守及轉換戰術。
    7. 足球物理及入球判定通過驗證。
    8. 主要足球技巧可以實際操作。
    9. 場景及畫面達到完整遊戲品質。
    10. 觸控介面適合 iPhone。
    11. 生涯、紀錄及存檔正常。
    12. 完成可執行的回歸測試及效能測試。
    13. 提供實際可玩版本、截圖及測試證據。
    14. GitHub 已同步並具備還原能力。
    15. 如實列出尚欠真機或外部驗證的項目。

    Owner 保留最後成品體驗及最終驗收。

    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    29. FINAL EXECUTION DIRECTIVE
    ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    你現在負責持續自主完成 Street Kings 雙運動版本。

    你擁有正常開發範圍內的產品、設計、工程、美術及技術決策權。

    請以完成一款真正好玩、具有質感、值得長期遊玩的街頭運動遊戲為目標。

    保留現有籃球的成果。
    繼續改善尚未完成的籃球問題。
    同步展開街頭足球擴展。
    自行研究。
    自行設計。
    自行決定。
    自行實作。
    自行測試。
    自行審核。
    自行修正。
    持續改善。
    定時匯報。
    持續交付可玩成果。

    不要重新要求 Owner 審核開發方案。
    不要等待 Owner 回覆「繼續」。
    不要因完成 Phase 而停止。
    不要將普通工程決定交回 Owner。
    不要在完成文件後結束任務。

    立即從目前實際工程狀態接續執行。

    EXECUTION — AUTHORIZED
    STREET BASKETBALL POLISH — CONTINUE
    STREET FOOTBALL EXPANSION — AUTHORIZED
    SHARED GAME ARCHITECTURE — AUTHORIZED
    IMPLEMENTATION — AUTHORIZED
    AUTONOMOUS DECISION MAKING — AUTHORIZED
    CONTINUOUS EXECUTION — REQUIRED
    PERIODIC PROGRESS REPORTING — REQUIRED
    OWNER INTERMEDIATE APPROVAL — NOT REQUIRED
    FINAL PRODUCT ACCEPTANCE — RESERVED FOR OWNER

    BEGIN NOW AND CONTINUE UNTIL DELIVERY.
