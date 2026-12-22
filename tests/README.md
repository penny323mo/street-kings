# 測試

| 指令 | 內容 |
|---|---|
| `tools/gdcheck.sh` | 編譯全部 GDScript（`--import` 不會回報 script 錯誤） |
| `godot --headless --path game -s ../tests/unit.gd` | Solver、投籃、確定性、replay、規則不變量、操作反應 |
| `python3 tests/sim_stats.py matches=120 level=2` | AI 對 AI 平行模擬及統計；可用 `level2=` 比較難度、`n=` 改人數 |
| `python3 docs/evidence/phase0-r2/check_docs.py` | 文件及需求追蹤 |

`godot` = `../tools/godot/Godot.app/Contents/MacOS/Godot`。任何失敗都以非 0 結束。
