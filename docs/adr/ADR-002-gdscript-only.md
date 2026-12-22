# ADR-002 — 只用 typed GDScript

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
Godot 4 C# 不支援 Web；extension 在 Web 需要特別編譯及 cross-origin isolation。

## 決定
Gameplay 全用 typed GDScript；GDExtension 預設禁止。

## 替代方案
C#：違反 Web 目標。C++：建置成本及除錯增加。

## 後果
CPU 熱點須早量度。

## 驗證或重評
P1-T15 profile

## R1 修訂建議（PROPOSED，未批准）
若 P1-T14 量度證明 iOS 接收時刻誤差 P95 > 4 ms，容許一個只讀 `UITouch.timestamp` 的小型 iOS native plugin 作例外；不含 gameplay、不用於 Web。須 OD-20 批准。

## R2 補充（PROPOSED，未批准）
4 ms 驗收分軟件段與物理段（`09` §4）。Plugin 只能改善軟件段；若超標來自觸控取樣率，plugin 沒有幫助，不應以此作批准理由。
