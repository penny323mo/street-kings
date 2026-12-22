# 10 — 素材研究與登記

狀態：研究清單；**沒有下載、購買或核准任何素材**。查閱日期 2026-12-22。
核實等級：**V** 直接讀到供應者頁面；**S** 只由搜尋摘要或第三方報道得知；**R** Independent Reviewer 直接讀到而作者未能讀到；**U** 未核實。授權解讀不是法律意見。

## 1. 動作

| ID | 名稱／網址 | 價格 | 授權重點 | 格式／骨架 | Retarget | iPhone 風險 | 等級 | 判斷 |
|---|---|---|---|---|---|---|---|---|
| AN-01 | [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) | 部分免費；itch.io 上 Pro US$9.99、Source US$14.99（S） | CC0，可商用、改、再分發，無須署名 | FBX、GLB、Blend；120+ clips；含 root motion 版 | 低 | 低 | V | **首選骨幹**；沒有籃球動作 |
| AN-02 | [CMU Motion Capture](http://mocap.cs.cmu.edu/)；[FBX 轉換](https://huggingface.co/datasets/gbionics/cmu-fbx) | 免費 | 轉換頁引述 CMU 條款：可複製、修改、再分發，可包含於商業產品，但**不可轉售數據本身**；CMU 原頁未能讀取 | FBX、BVH；Subject 06 有前／後／側運球、crossover、胯下、運球接射 | 中高：舊資料、無手指、需清理 | 低 | S | **P1 運球研究素材** |
| AN-03 | Anderson Rohr Free mocap pack 09: Basketball（[原作者 Gumroad 頁](https://andersonrohr.gumroad.com/l/mocap_pack9?layout=profile)） | 免費（可自願付款） | 原作者頁：個人及商業項目免費使用，無須署名；不可把 pack 當作獨立產品再分發、轉售或重新包裝。詳見 §1.1 | 23 個 FBX、合共 4 分鐘、60 FPS；Rokoko Default、iClone、Manny（UE5）骨架 | 中 | 低 | **V**（頁面）U（包內條款） | **最有價值的免費候選**；下載獲批後先核對包內文件 |
| AN-04 | [Mixamo](https://www.mixamo.com/) | 免費（Adobe 帳戶） | [官方 FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html)：**Independent Reviewer 已直接讀取**（頁面標示 Last updated Sep 14, 2021），確認角色及動畫可免版稅用於個人、商業、非牟利項目，包括製作遊戲。作者 R1 兩次讀取均為 HTTP 403，**作者沒有親自讀到**。原頁未直接解答可提取 Web 資料包及第三方 AI training 的權利；Adobe 員工[論壇帖](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400)稱不可分發 raw 檔、不可用於訓練 ML。**瀏覽器可提取的動畫是否等同分發，仍無明確答案** | FBX | 低中 | 低 | R（遊戲使用）U（Web、AI） | **不可用於 Web build**，直至取得明確答覆；暫不採用的政策維持 |
| AN-05 | [AA Basic Basketball Movement](https://marketplace.unity.com/packages/3d/animations/aa-basic-basketball-movement-animations-package-260347) | US$69.99 | Unity Asset Store EULA，Extension Asset（按席） | FBX；約 167 clips（S） | 中，未試 | 低 | V（價）S（數量） | 方案 B 首選候選，先看片及詢問 Godot／Web 使用 |
| AN-06 | [Basketball Avatars Actions](https://assetstore.unity.com/packages/3d/animations/basketball-avatars-actions-233384) | US$69.99（S） | 同上 | 約 123 clips（S） | 中 | 低 | S | 方案 B 次選 |
| AN-07 | [Studio33 Basketball 8](https://marketplace.unity.com/packages/3d/animations/studio33-interactive-basketball-8-231179) | US$1,200 | 同上；ArtStation 版另有 Standard US$1,200／Extended US$3,600（S） | 960 MB；1,200+ 動作（S） | 中 | 低 | V（價） | 方案 C 候選；一致性可能最好，但必須先試片 |
| AN-08 | 自行拍攝＋[Rokoko Vision](https://www.rokoko.com/products/vision) | 免費層約每月 30 秒（S）；付費另計 | 需核實輸出商用權利；另需表演者同意書 | FBX | 中 | 低 | S | 補缺 |

### 1.1 AN-03 條款分層（查閱 2026-12-22）

| 層 | 狀態 | 內容 |
|---|---|---|
| 原作者頁授權 | V：直接讀到頁面內嵌描述 | 可用於 games、cinematics、3D/VFX 或其他創作；個人及商業免費；署名非必須；不可 redistribute、resell、repackage 為 standalone product |
| 實際下載包內條款 | **U**：沒有下載 | 可能另有 license 檔；獲批下載後先比對，不一致則停用並查詢 |
| Web distribution | **未提及** | 遊戲內使用獲准；但 Web build 的 PCK 可被解包，是否算再分發未有說明。用於 Web 前取得作者書面答覆 |
| AI training | **未提及** | 沒有禁止不等於授權。素材上載至可能用作訓練的平台前同樣要確認 |

頁面列出的 23 段：定點運球 1、運球 6、胸前傳球 2、背後傳球 1、發球 1、防守站姿 1、防守加封阻 1、投籃封阻 2、上籃 1、中距離 2、入樽 2、罰球 1、三分 1、絕殺 1。**沒有**明確標示 crossover、換手、急停、左右手配對或球軌跡，因此仍不能取代補缺及清理。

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
| 已列項目小計 | **US$0** | **約 US$115–305** | **約 US$7,000–20,200**（ESTIMATE） |
| 未包括 | 備份碟 | 備份碟、稅、匯兌 | **自訂捕捉或動畫師**、備份碟、稅、匯兌、角色修改輪次；若 AN-07 需 Extended 授權，另加約 US$2,400 |
| Owner 清理時間 | 最高 | 高 | 中，但增加管理及驗收 |
| 可達品質 | P1–P3 足夠；正式品質風險高 | 動作覆蓋較完整；角色仍是瓶頸 | 最有機會達到 Premium 目標 |

核算：B 下限 15＋70＋0＋30 = 115，上限 15＋70＋70＋80＋70 = 305。C 下限 1,200＋6×800＋1,000 = 7,000，上限 1,200＋6×2,500＋4,000 = 20,200；v0.1 把「自訂捕捉或動畫師」寫入方案 C 但沒有計價，所以 **20,200 不是上限**，須取得報價才可批准。Apple 年費、hosting 見 Master 第 23 章。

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

Phase 0 時登記正式素材為 0 項；現況見 §8。

## 8. 已採用素材（1.0.0-rc.1）

全部免費；沒有購買、沒有 AI 生成素材、沒有 Mixamo、Unity Asset Store、VRoid 或真人／球會肖像。每個 runtime 檔案的來源、授權及 SHA-256 在 `game/assets/manifest.json`，`tests/assets.py` 逐個核對；遊戲內「設定 → 製作資料」顯示授權文字。

| ID | 素材 | 來源 | 授權 | 用途 | Web |
|---|---|---|---|---|---|
| AN-02 | CMU Graphics Lab Motion Capture Database | <https://huggingface.co/datasets/gbionics/cmu-fbx>（原庫 <http://mocap.cs.cmu.edu/>） | 可複製、修改、再分發及用於商業產品；不可轉售數據本身。條款由轉換頁引述，**CMU 原頁作者未能直接讀到** | 24 個動作片段，經 `bake_anim.py` retarget | 可 |
| CH-06 | Blender Studio Human Base Meshes v1.4.1 | <https://download.blender.org/demo/asset-bundles/human-base-meshes/> | CC0 1.0 | 身體拓撲；外形、頭髮、衣服、面部、顏色由 `build_chars.py` 自製 | 可 |
| FT-01 | Noto Sans TC | Google Fonts | SIL OFL 1.1 | 中文 UI（subset） | 可 |
| FT-02 | Anton、Barlow Condensed | Google Fonts | SIL OFL 1.1 | 數字、英文 | 可 |
| AU-05 | 全部音效、音樂、觀眾聲 | `tools/pipeline/audio.py` 合成 | 自有 | — | 可 |
| EN-05 | 三個球場、貼圖、shader、圖示 | `env.py`、`env_themes.py`、`court_tex.py`、`icon.py` | 自有 | — | 可 |

- CH-06 壓縮檔 SHA-256：`811f43accbb31a88266d932f8f5563b2d13586fca0ba2693aad1f5fe582b3515`。
- 原始檔在 `../source-assets/`，不入 Git；全部可由上述網址重新取得，其餘可用程式重建。
- §1–§6 是 Phase 0 的研究紀錄，其中「候選」項目均沒有採用。
