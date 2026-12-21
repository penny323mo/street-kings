# 10 — 素材研究與登記

狀態：研究清單；**沒有下載、購買或核准任何素材**。查閱日期 2026-12-22。
核實等級：**V** 直接讀到供應者頁面；**S** 只由搜尋摘要或第三方報道得知；**U** 未核實。授權解讀不是法律意見。

## 1. 動作

| ID | 名稱／網址 | 價格 | 授權重點 | 格式／骨架 | Retarget | iPhone 風險 | 等級 | 判斷 |
|---|---|---|---|---|---|---|---|---|
| AN-01 | [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) | 部分免費；itch.io 上 Pro US$9.99、Source US$14.99（S） | CC0，可商用、改、再分發，無須署名 | FBX、GLB、Blend；120+ clips；含 root motion 版 | 低 | 低 | V | **首選骨幹**；沒有籃球動作 |
| AN-02 | [CMU Motion Capture](http://mocap.cs.cmu.edu/)；[FBX 轉換](https://huggingface.co/datasets/gbionics/cmu-fbx) | 免費 | 轉換頁引述 CMU 條款：可複製、修改、再分發，可包含於商業產品，但**不可轉售數據本身**；CMU 原頁未能讀取 | FBX、BVH；Subject 06 有前／後／側運球、crossover、胯下、運球接射 | 中高：舊資料、無手指、需清理 | 低 | S | **P1 運球研究素材** |
| AN-03 | Anderson Rohr Free mocap pack 09: Basketball（[80.lv 報道](https://80.lv/articles/get-this-free-pack-of-motion-capture-data-for-creating-basketball-player-animations)） | 免費 | 報道稱可私人及商業使用、無須署名；Gumroad 原條款未讀 | 23 個 FBX、60 FPS，Rokoko／iClone／Manny 骨架；運球變化、胸前傳球、阻攻、入樽、上籃、防守站姿、背後傳球 | 中 | 低 | S | **最有價值的免費候選**；P1 前須讀原條款 |
| AN-04 | [Mixamo](https://www.mixamo.com/) | 免費（Adobe 帳戶） | 社群引述 FAQ：可免版稅用於遊戲；不可分發 raw character／animation files，也不可用於訓練 AI。**瀏覽器內可提取的動畫是否等同分發，現時社群討論沒有定論**（[討論](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400)）；官方 FAQ 未能讀取 | FBX | 低中 | 低 | S | **不可用於 Web build**，直至取得明確答覆；因此預設避免 |
| AN-05 | [AA Basic Basketball Movement](https://marketplace.unity.com/packages/3d/animations/aa-basic-basketball-movement-animations-package-260347) | US$69.99 | Unity Asset Store EULA，Extension Asset（按席） | FBX；約 167 clips（S） | 中，未試 | 低 | V（價）S（數量） | 方案 B 首選候選，先看片及詢問 Godot／Web 使用 |
| AN-06 | [Basketball Avatars Actions](https://assetstore.unity.com/packages/3d/animations/basketball-avatars-actions-233384) | US$69.99（S） | 同上 | 約 123 clips（S） | 中 | 低 | S | 方案 B 次選 |
| AN-07 | [Studio33 Basketball 8](https://marketplace.unity.com/packages/3d/animations/studio33-interactive-basketball-8-231179) | US$1,200 | 同上；ArtStation 版另有 Standard US$1,200／Extended US$3,600（S） | 960 MB；1,200+ 動作（S） | 中 | 低 | V（價） | 方案 C 候選；一致性可能最好，但必須先試片 |
| AN-08 | 自行拍攝＋[Rokoko Vision](https://www.rokoko.com/products/vision) | 免費層約每月 30 秒（S）；付費另計 | 需核實輸出商用權利；另需表演者同意書 | FBX | 中 | 低 | S | 補缺 |

Unity Asset Store EULA（V）：非 Restricted 資產可「作為 embedded component」放入 Licensed Product，條文未見限定 Unity 引擎，但亦禁止用於 AI／ML 訓練。購買前仍應向 publisher 書面確認 Godot 及 Web 用途。

## 2. 角色

| ID | 名稱 | 價格 | 授權 | 格式 | Godot | 風險 | 等級 | 判斷 |
|---|---|---|---|---|---|---|---|---|
| CH-01 | [VRoid Studio](https://vroid.com/en/studio) | 免費 | [官方指引](https://vroid.com/en/studio/guidelines)：個人或公司可商用其提供的 mesh、texture、preset，除非該項另有條款；可用於遊戲 | VRM | 經 Blender 或 godot-vrm | 三角形、材質、spring 偏多；須減面 | V | P1 候選角色 |
| CH-02 | [godot-vrm](https://github.com/V-Sekai/godot-vrm) | 免費 | 素材庫標示 MIT；GitHub API 未能判定，須逐檔看 | addon | 活躍至 2026-07 | addon 升級依賴 | V（活躍）S（授權） | 只在匯入階段用 |
| CH-03 | Quaternius／Kenney base characters | 免費為主 | CC0（[Kenney](https://kenney.nl/support) V） | GLB／FBX | 良好 | 低 | V | 灰盒及 NPC |
| CH-04 | 自製 base mesh | 工時 | 自有 | Blend → GLB | 良好 | 可控 | — | P4 目標之一 |
| CH-05 | 委託製作 | 按報價 | 合約必須轉讓或明確授權 | 指定 | 指定 | 可控 | U | 方案 C |

Hair、face、sportswear、shoes：未找到同時符合風格、授權與手機預算而又已核實的整套素材。**標記為缺口**，計劃為 VRoid 髮型改造、自製運動服模組及一個可換色的原創鞋模。不列出未核實商品充數。

## 3. 環境、材質、shader、VFX

| ID | 來源 | 授權 | 用途 | 等級 |
|---|---|---|---|---|
| EN-01 | [Poly Haven](https://polyhaven.com/license) | CC0，可商用及再分發 | 混凝土、金屬、HDRI；須縮貼圖 | V |
| EN-02 | [Kenney](https://kenney.nl/support) | CC0，毋須署名；勿用其 logo | UI 圖示、灰盒道具 | V |
| EN-03 | [Quaternius](https://quaternius.com/) | 個別頁確認 CC0 | 城市道具原型 | V（動作包）U（其他逐包） |
| EN-04 | [Fab](https://www.fab.com/eula) | Standard License 摘要：可商用、可用於任何兼容工具；不可單獨轉售或再分發 | 付費環境 | V（摘要） |
| SH-01 | 自製 toon shader | 自有 | 正式 | — |
| VF-01 | 自製粒子、貼圖 | 自有 | 正式 | — |

籃球場、籃框、籃網：建議自製；幾何簡單，且要精確配合物理尺寸。

## 4. 聲音

| ID | 來源 | 授權 | 狀態 |
|---|---|---|---|
| AU-01 | [Freesound](https://freesound.org/) | 逐檔 CC0／CC-BY／CC-BY-NC；只收 CC0 或已批准 CC-BY，**拒絕 NC** | 未選檔，U |
| AU-02 | Sonniss GameAudioGDC | 自有免版稅條款；搜尋摘要稱可商用、不可訓練 AI；是否含籃球聲未知 | S |
| AU-03 | Owner 實地錄音 | 自有；同行人聲須同意 | 籃球、鞋、籃框最推薦，手機錄音已可作原型 |
| AU-04 | 音樂：委託或明確商用授權曲庫 | 合約須含 app、web、宣傳、串流 | 未選，U |

## 5. 授權規則
1. 每項素材進 repo 前必須有 `AssetRecord`、購買或下載頁快照、授權副本、日期及 checksum。
2. **Web 發行測試：** PCK 可以被解包。凡條款禁止 raw file 分發、或只容許不可提取形式者，不可進 Web build。加密 PCK 只提高門檻：金鑰仍在客戶端，不能改變授權事實。
3. CC-BY 需在 credits 顯示；CC-BY-SA、NC、ND、Editorial 一律拒絕。
4. **AI 訓練：** Vercel 條款訂明 Hobby 方案內容可被用於模型訓練（[條款](https://vercel.com/legal/terms)）。Mixamo、Unity Asset Store、Sonniss 均有禁止 AI 訓練的條款或報道；把這些素材放上 Hobby 部署可能產生衝突。見 OD-07。
5. AI 生成素材：Phase 0 沒有使用。日後採用須經 OD-16，記錄工具、輸入、條款及相似度檢查。
6. 將付費素材放入 Git（即使 private）前，須確認條款准許協作者或雲端 agent 存取。

## 6. 三個成本方案（未批准任何支出）

| | A. Free first | B. US$100–300 | C. Premium indie |
|---|---|---|---|
| 動作 | AN-01＋02＋03＋自捕捉 | A＋AN-01 Pro/Source 約 $15＋AN-05 $70，視乎試片再加 AN-06 $70 | AN-07 $1,200＋自訂捕捉或動畫師 |
| 角色 | VRoid 改造 | 同左，另買少量服裝／鞋參考資產 $0–80 | 六名委託角色，每名粗估 $800–2,500（ESTIMATE，未取報價） |
| 環境、聲音 | CC0＋自製＋自錄 | 聲音或環境 $30–70 | $1,000–4,000 |
| 現金合計 | **US$0** | **約 US$115–305** | **約 US$7,000–20,200**（ESTIMATE） |
| Owner 清理時間 | 最高 | 高 | 中，但增加管理及驗收 |
| 可達品質 | P1–P3 足夠；正式品質風險高 | 動作覆蓋較完整；角色仍是瓶頸 | 最有機會達到 Premium 目標 |

**建議：** P1 用 A。只在 P1 量出清理成本後，以一個動作包試 B。P4 的角色質量極可能需要 C 的一部分，尤其是角色委託；這點應現在就讓 Owner 知道，而不是留到 Vertical Slice。

## 7. Asset manifest 範本

| 欄位 | 例 |
|---|---|
| asset_id | `ANIM-CMU-06-12` |
| source_url / author / obtained_at | |
| version | 供應者版本或下載日期 |
| license_id / license_copy / web_ok / ai_restriction | |
| relative_path | `source-assets/mocap/...` |
| size_bytes / sha256 | |
| derived_from / processing_steps | |
| runtime_dependency | `true/false` |
| backup_location / restore_procedure / last_restore_test | |

目前登記正式素材：**0 項**。
