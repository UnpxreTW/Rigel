-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 插件命名空間：插件名與版本常數。

---@class RigelNamespace
---@field addonName string 插件名
---@field VERSION string 版本常數
---@field Locale RigelLocale
---@field Client RigelClient
---@field DamageTypes RigelDamageTypes
---@field Appearance RigelAppearance
---@field Ranking RigelRanking
---@field NumberFormat RigelNumberFormat
---@field Icon RigelIcon
---@field Presentation RigelPresentation
---@field Sessions RigelSessions
---@field Breakdown RigelBreakdown
---@field PanelModel RigelPanelModel
---@field Panel RigelPanel
---@field Scheduler RigelScheduler
---@field Readability RigelReadability
---@field Layout RigelLayout
---@field Header RigelHeader
---@field database? { rowCount: integer } 存檔；尚未載入時為 nil

---@type string, RigelNamespace
local addonName, private = ...

private.addonName = addonName
private.VERSION = "0.1.0"
