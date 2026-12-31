-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 外觀的可選項目：組成提示的底圖與框線、計量條的材質、量表的擺放位置與數字的位置。
--
-- Note: 材質只用遊戲內建的名稱。框線的縮放比例與外擴的量，是看材質圖量出來的。

---@type string, RigelNamespace
local _, private = ...
local localize = private.Locale.text

---@class RigelChoice
---@field value string 這個選項的代號
---@field label string 顯示的名稱
---@field available? fun(): boolean 這個客戶端能不能用；沒有這一欄的一定列出

---@class RigelBorder: RigelChoice
---@field pieces? table<string, string> 四角與四邊的材質名；「沒有」不帶
---@field scale? number 整組縮放的比例
---@field outset? number 框線往外擴多少
---@field backdrop? number 底圖往外擴多少，負值是往內收；讓底圖的邊落在框線下面

---@class RigelBarMaterial: RigelChoice
---@field fill? string 填色的材質名；「純色」不帶
---@field background? string 底圖的材質名；「純色」不帶
---@field desaturateBackground? boolean 底圖要去色

---@class RigelAppearance
local Appearance = {}
private.Appearance = Appearance

Appearance.METER_ATLAS = "damagemeters-background"
Appearance.PARCHMENT_TILE_ATLAS = "AdventureMap_TileBg_Parchment"
-- 能平鋪的羊皮紙用不了時，改成整張拉伸這一張。
Appearance.PARCHMENT_CARD_ATLAS = "ui-frame-neutral-cardparchment"

---@param name string
---@return table|nil info 查不到時回傳 nil
function Appearance.atlasInfo(name)
	local textures = _G.C_Texture
	if not textures or not textures.GetAtlasInfo then
		return nil
	end
	-- pcall：遊戲函式不接受這個名稱時，當作沒有。
	local ok, info = pcall(textures.GetAtlasInfo, name)
	if ok then
		return info
	end
	return nil
end

local function hasAtlas(name)
	return Appearance.atlasInfo(name) ~= nil
end

---羊皮紙能不能橫向與縱向都平鋪。
---@return boolean
function Appearance.hasParchmentTile()
	local info = Appearance.atlasInfo(Appearance.PARCHMENT_TILE_ATLAS)
	return info ~= nil and info.tilesHorizontally == true and info.tilesVertically == true
end

---@type RigelChoice[]
Appearance.BACKGROUNDS = {
	{ value = "plain", label = localize("backgroundPlain") },
	{
		value = "meter",
		label = localize("backgroundMeter"),
		available = function()
			return hasAtlas(Appearance.METER_ATLAS)
		end,
	},
	{
		value = "parchment",
		label = localize("backgroundParchment"),
		available = function()
			return Appearance.hasParchmentTile() or hasAtlas(Appearance.PARCHMENT_CARD_ATLAS)
		end,
	},
}

-- 名稱開頭的 `_` 與 `!` 是材質名的一部分，分別是橫向與縱向平鋪的邊。
local function pieces(group)
	local prefix = group .. "-nineslice-"
	return {
		topLeft = prefix .. "cornertopleft",
		topRight = prefix .. "cornertopright",
		bottomLeft = prefix .. "cornerbottomleft",
		bottomRight = prefix .. "cornerbottomright",
		top = "_" .. prefix .. "edgetop",
		bottom = "_" .. prefix .. "edgebottom",
		left = "!" .. prefix .. "edgeleft",
		right = "!" .. prefix .. "edgeright",
	}
end

-- 八片缺任何一片，整組就不能用。
local function border(value, label, scale, outset, backdrop)
	local names = pieces(value)
	return {
		value = value,
		label = label,
		pieces = names,
		scale = scale,
		outset = outset,
		backdrop = backdrop,
		available = function()
			for _, name in pairs(names) do
				if not hasAtlas(name) then
					return false
				end
			end
			return true
		end,
	}
end

---@type RigelBorder[]
Appearance.BORDERS = {
	{ value = "none", label = localize("borderNone") },
	border("achievement-wood", localize("borderWood"), 0.5, 6, -1),
	border("textpanel", localize("borderTextPanel"), 1, 6, 1),
	border("tooltip", localize("borderTooltip"), 1, 1, -2),
	border("dialogbox", localize("borderDialogBox"), 1, 8, 0),
	border("toast", localize("borderToast"), 1, 4, -1),
	border("genericmetal2", localize("borderMetal"), 0.5, 11, 2),
	border("optionsframe", localize("borderThinLine"), 1, 9, -4),
}

---@type RigelChoice[]
Appearance.PLACEMENTS = {
	{ value = "tracker", label = localize("placementTracker") },
}

-- 填色與底圖缺任何一張，整組就不能用。
local function barMaterial(value, label, fill, background)
	return {
		value = value,
		label = label,
		fill = fill,
		background = background,
		available = function()
			return hasAtlas(fill) and hasAtlas(background)
		end,
	}
end

---預設的計量條材質；選的那一組用不了時，畫的那一端要退回這一組。
---
---Note: 沒有 `available`，缺材質也照列；畫的那一端要自己準備純色的退路。
---@type RigelBarMaterial
Appearance.DEFAULT_BAR_MATERIAL = {
	value = "castingbar",
	label = localize("barMaterialCastingBar"),
	fill = "ui-castingbar-filling-standard",
	background = "ui-castingbar-background",
	desaturateBackground = true,
}

---@type RigelBarMaterial[]
Appearance.BAR_MATERIALS = {
	Appearance.DEFAULT_BAR_MATERIAL,
	barMaterial(
		"cooldownmanager",
		localize("barMaterialCooldownManager"),
		"ui-hud-cooldownmanager-bar",
		"ui-hud-cooldownmanager-bar-bg"
	),
	barMaterial("framebar", localize("barMaterialFrameBar"), "ui-frame-bar-fill-white", "ui-damagemeters-bar-shadowbg"),
	{ value = "plain", label = localize("barMaterialPlain") },
}

---每一種怎麼擺由 `Layout.numberPlacement` 依代號計算。
---@type RigelChoice[]
Appearance.NUMBER_POSITIONS = {
	{ value = "name", label = localize("numberPositionName") },
	{ value = "bar", label = localize("numberPositionBar") },
	{ value = "outside", label = localize("numberPositionOutside") },
}

---依代號找選項；不看這個客戶端能不能用。
---@generic Choice: RigelChoice
---@param choices Choice[]
---@param value any
---@return Choice|nil
function Appearance.find(choices, value)
	for _, choice in ipairs(choices) do
		if choice.value == value then
			return choice
		end
	end
	return nil
end
