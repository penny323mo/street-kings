# ADR-007 — Utility AI 加輕量團隊 tactician

狀態：**PROPOSED**（待 Owner 批准）｜2026-12-22

## 背景
三人空間需要連續比較及可解釋。

## 決定
Utility 選意圖，FSM 執行，團隊分角色；不加 Behavior Tree。

## 替代方案
純 FSM：組合爆炸。BT：適合腳本但與 utility 重疊。ML：難控。

## 後果
權重需標註情境校準。

## 驗證或重評
P2-T08、P3-T04
