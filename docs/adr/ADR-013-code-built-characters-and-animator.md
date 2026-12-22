# ADR-013 — 程式建造角色、自製格式及 animator

狀態：**ACCEPTED**（Amendment 002 授權；作者決定，未經獨立審核）｜2026-12-22｜取代 ADR-005 中 AnimationTree 部分

## 背景
沒有動畫師、沒有預算，Owner 不應做清理工作。動作須由 simulation 的 tick 決定時序。

## 決定
- 角色由 `tools/pipeline/build_chars.py` 建造：CC0 人體拓撲，按每名角色的比例變形、加衣服、髮型及貼圖，輸出 `.skm`（23 骨）。
- 動作來自 CMU mocap，由 `bake_anim.py` retarget 成 22 個 clip（`clips.bin`，154 KB）。
- `Animator`（GDScript）按 tick 取樣、混合，再做腳掌固定、手部 IK、看球及角色風格修正；不用 `AnimationTree`。

## 後果
- 由原始素材到遊戲可一條指令重建；修改角色不需要人手清理。
- 手指沒有獨立骨；面部只有貼圖。
- 動作質素由 `tests/anim_contact.gd` 量度，不靠主觀印象。

## 替代方案
AnimationTree：編輯器友善，但時序與 tick 對齊、headless 量度均較難。
