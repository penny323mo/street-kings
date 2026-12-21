# 19 — Web Export 策略

版本 0.1｜查閱 2026-12-22

## 1. 定位
Web 是 **Owner 遠端試玩與審核通道**，之後可以成為試玩版；它不是 iPhone 原生版的效能代表，也不能取代真機 gate。

## 2. 官方限制（VERIFIED FACT）
來源：[Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

| 事實 | 影響 |
|---|---|
| 只支援 WebGL 2.0／Compatibility；沒有 WebGPU | Shader 必須雙 renderer 驗證 |
| Godot 4 C# 不能匯出 Web | 排除 C# |
| 單線程是預設及建議；在 macOS／iOS 兼容較好 | 採用 |
| 多線程及 GDExtension 需要 COOP／COEP cross-origin isolation | 不用 |
| 官方指原生「performance by a significant margin」較好，並指 Safari 的 WebGL 2 有較多問題 | Web 效能目標另訂 |
| 預設 sample audio 不支援 AudioEffect、reverb、doppler、procedural audio | 聲音雙路設計 |
| 分頁不活躍時遊戲暫停 | 必須處理恢復及卡鍵 |
| 音訊、fullscreen 須由使用者操作觸發 | Title 有「輕觸開始」 |
| `user://` 靠 IndexedDB，私隱模式不保存 | 提示＋匯出存檔 |
| Service worker **沒有自動 cache busting** | 初期不啟用 PWA |
| WASM 壓縮後約原來四分之一 | 須確認 Brotli／gzip 實際生效 |

已知風險 issue：iOS WebKit 播放聲音時頁面崩潰 [#116750](https://github.com/godotengine/godot/issues/116750)（open）、SubViewport 引致 context lost [#100272](https://github.com/godotengine/godot/issues/100272)（open）、觸控 index [#95941](https://github.com/godotengine/godot/issues/95941)（open）。因此 Web 版避免 `SubViewport`，並把聲音壓力測試列入 P1。

## 3. 共用與差異

| 共用 100% | 由 `PlatformService`／`QualityProfile` 處理 |
|---|---|
| Simulation、規則、AI、角色資料、動作 metadata、UI 邏輯、save schema | Renderer、貼圖大小、shadow、outline、觀眾、VFX、render scale、音效路徑、haptic、fullscreen、存檔位置 |

不可在 gameplay code 寫 `if web`；CI 檢查 `sim/`、`ai/` 沒有平台判斷。Web 降級只寫在 Web quality profile，原生 golden screenshots 分開，避免靜默拉低原生品質。

## 4. 大小與載入
- TARGET：傳輸 ≤ 40 MB；解壓後全部檔案 ≤ 90 MB；WASM heap ≤ 256 MB。
- Vercel Hobby 的 CLI 部署 source upload 上限為 100 MB（[Limits](https://vercel.com/docs/limits)），因此 CI 在 90 MB 失敗、75 MB 警告。
- Fast Data Transfer 每月含 100 GB：以 40 MB 計約 2,500 次無 cache 載入，供內部測試足夠。
- 第一載：loader＋engine＋一個球場。後續球場以額外 PCK 按需下載；P6 才實作。
- 自訂精簡 export template 可減細 WASM，但增加建置維護；只在超標時採用。

## 5. Cache 與版本
每個 build 放在**不可變目錄**，解決 HTML、WASM、PCK 混版：

```text
/index.html                 no-store；只讀 version.json 並轉入最新 build
/version.json               no-store；{version, sha, build, date, path}
/b/<sha12>/index.html       no-cache
/b/<sha12>/index.js|wasm|pck  max-age=31536000, immutable
```

啟動時遊戲內嵌 `BuildInfo.sha` 與 `/version.json` 比較：不同就顯示「有新版本」，由玩家按下更新；比賽中不強制。Loader 核對 JS、WASM、PCK 同屬一個 manifest（大小＋hash），不符則不啟動。

PWA 只在 P5 後研究，條件是 service worker 以 SHA 命名 cache、啟用後清除舊 cache、並測試舊→新→回滾。受 Vercel 登入保護的網站，加入主畫面後 session 是否保留為 UNVERIFIED。

## 6. 存檔
IndexedDB 容量不是問題，持久性才是：WebKit 說明預設為 best-effort，可被清除，並可要求 persistent mode（[WebKit](https://webkit.org/blog/14403/updates-to-storage-policy/)）。策略：請求 persistent、每次結束比賽保存、提供存檔碼、版本化。不同 Preview URL 屬不同 origin，**存檔不共用**；固定測試入口可以減少這問題。

## 7. 素材提取
Web build 內所有素材都應視為可被取得。Deployment protection 只減少接觸者。授權條件見 `10` §5。

## 8. Web 驗收（P1）
Owner iPhone Safari：載入成功、三點觸控正常、聲音開啟後連續 15 分鐘無重載、背景 30 秒後恢復、旋轉與 safe area、版本 SHA 正確、P95 ≤ 33.3 ms。

若 Safari 因引擎問題不能穩定運行 15 分鐘：Web 降為「桌面瀏覽器＋1v1 練習場」試玩通道，iPhone 遠端測試改用 TestFlight；此更改必須由 Owner 批准。
