-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 外觀的可選項目：數字的位置。

---@type string, RigelNamespace
local _, private = ...
local localize = private.Locale.text

---@class RigelChoice
---@field value string 這個選項的代號
---@field label string 顯示的名稱

---@class RigelAppearance
local Appearance = {}
private.Appearance = Appearance

---每一種怎麼擺由 `Layout.numberPlacement` 依代號計算。
---@type RigelChoice[]
Appearance.NUMBER_POSITIONS = {
	{ value = "name", label = localize("numberPositionName") },
	{ value = "bar", label = localize("numberPositionBar") },
	{ value = "outside", label = localize("numberPositionOutside") },
}
