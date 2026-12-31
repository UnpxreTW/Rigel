-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local function load()
	local private = {}
	for _, path in ipairs({ "Core/Locale.lua", "Locales/zhTW.lua", "Core/Appearance.lua", "Core/Layout.lua" }) do
		assert(loadfile(path))("Rigel", private)
	end
	return private
end

describe("Appearance", function()
	local private = load()
	local Appearance = private.Appearance

	after_each(function()
		_G.C_Texture = nil
	end)

	-- 假的材質表：每個名稱都有，除了 `missing` 列出的；羊皮紙預設能平鋪。
	local function install(missing, tile)
		_G.C_Texture = {
			GetAtlasInfo = function(name)
				if missing and missing[name] then
					return nil
				end
				return tile or { tilesHorizontally = true, tilesVertically = true }
			end,
		}
	end

	local function names(choices)
		local found = {}
		for index, choice in ipairs(choices) do
			found[index] = choice.value .. "：" .. choice.label
		end
		return found
	end

	-- 這個客戶端能用的代號。
	local function usable(choices)
		local found = {}
		for _, choice in ipairs(choices) do
			if not choice.available or choice.available() then
				found[#found + 1] = choice.value
			end
		end
		return found
	end

	it("底圖、框線、擺放位置與計量條材質的代號與名稱固定", function()
		assert.are.same({
			"plain：純色",
			"meter：內建傷害統計的底",
			"parchment：羊皮紙",
		}, names(Appearance.BACKGROUNDS))
		assert.are.same({
			"none：沒有",
			"achievement-wood：木框",
			"textpanel：文字板框",
			"tooltip：提示框細邊",
			"dialogbox：對話框",
			"toast：通知框",
			"genericmetal2：金屬框",
			"optionsframe：細線框",
		}, names(Appearance.BORDERS))
		assert.are.same({ "tracker：貼齊任務列表上緣" }, names(Appearance.PLACEMENTS))
		assert.are.same({
			"castingbar：施法條",
			"cooldownmanager：冷卻管理器的條",
			"framebar：白色進度條",
			"plain：純色",
		}, names(Appearance.BAR_MATERIALS))
	end)

	it("材質都在時全部能用", function()
		install()
		assert.are.equal(3, #usable(Appearance.BACKGROUNDS))
		assert.are.equal(8, #usable(Appearance.BORDERS))
		assert.are.equal(4, #usable(Appearance.BAR_MATERIALS))
	end)

	it("查不到材質資訊的客戶端，只剩不用材質的選項與預設的計量條材質", function()
		for _, textures in ipairs({
			false,
			{},
			{
				GetAtlasInfo = function()
					error("不認得的名稱")
				end,
			},
		}) do
			_G.C_Texture = textures or nil
			assert.are.same({ "plain" }, usable(Appearance.BACKGROUNDS))
			assert.are.same({ "none" }, usable(Appearance.BORDERS))
			assert.are.same({ "castingbar", "plain" }, usable(Appearance.BAR_MATERIALS))
		end
	end)

	it("羊皮紙橫向與縱向都能平鋪才算能平鋪；不能時有拉伸用的那一張就能用", function()
		local card = { ["ui-frame-neutral-cardparchment"] = true }
		install(card)
		assert.is_true(Appearance.hasParchmentTile())
		assert.are.same({ "plain", "meter", "parchment" }, usable(Appearance.BACKGROUNDS))
		for _, tile in ipairs({ { tilesHorizontally = true }, { tilesVertically = true } }) do
			install(nil, tile)
			assert.is_false(Appearance.hasParchmentTile())
			assert.are.same({ "plain", "meter", "parchment" }, usable(Appearance.BACKGROUNDS))
			install(card, tile)
			assert.are.same({ "plain", "meter" }, usable(Appearance.BACKGROUNDS))
		end
		install({ ["damagemeters-background"] = true })
		assert.are.same({ "plain", "parchment" }, usable(Appearance.BACKGROUNDS))
	end)

	it("框線由四角與四邊組成，缺任何一片整組不能用", function()
		local pieces = {
			topLeft = "toast-nineslice-cornertopleft",
			topRight = "toast-nineslice-cornertopright",
			bottomLeft = "toast-nineslice-cornerbottomleft",
			bottomRight = "toast-nineslice-cornerbottomright",
			top = "_toast-nineslice-edgetop",
			bottom = "_toast-nineslice-edgebottom",
			left = "!toast-nineslice-edgeleft",
			right = "!toast-nineslice-edgeright",
		}
		local toast = Appearance.find(Appearance.BORDERS, "toast")
		assert.are.same(pieces, toast.pieces)
		for _, name in pairs(pieces) do
			install({ [name] = true })
			assert.is_false(toast.available())
			assert.are.equal(7, #usable(Appearance.BORDERS))
		end
	end)

	it("計量條的填色與底圖成組，只有預設那一組的底圖要去色", function()
		local materials = {}
		for index, material in ipairs(Appearance.BAR_MATERIALS) do
			materials[index] = { material.fill, material.background, material.desaturateBackground }
		end
		assert.are.same({
			{ "ui-castingbar-filling-standard", "ui-castingbar-background", true },
			{ "ui-hud-cooldownmanager-bar", "ui-hud-cooldownmanager-bar-bg" },
			{ "ui-frame-bar-fill-white", "ui-damagemeters-bar-shadowbg" },
			{},
		}, materials)
	end)

	it("計量條材質缺填色或底圖時不能用，預設的那一組照列", function()
		for _, name in ipairs({ "ui-hud-cooldownmanager-bar", "ui-hud-cooldownmanager-bar-bg" }) do
			install({ [name] = true })
			assert.are.same({ "castingbar", "framebar", "plain" }, usable(Appearance.BAR_MATERIALS))
		end
		install({ ["ui-castingbar-filling-standard"] = true, ["ui-castingbar-background"] = true })
		assert.are.equal(4, #usable(Appearance.BAR_MATERIALS))
		assert.are.equal("castingbar", Appearance.DEFAULT_BAR_MATERIAL.value)
	end)

	it("依代號找選項，不認得的回傳 nil", function()
		assert.are.equal(Appearance.BORDERS[6], Appearance.find(Appearance.BORDERS, "toast"))
		assert.is_nil(Appearance.find(Appearance.BORDERS, "castingbar"))
		assert.is_nil(Appearance.find(Appearance.BORDERS, nil))
	end)

	it("數字位置有三種，代號與名稱固定", function()
		assert.are.same({
			{ value = "name", label = "名字那一行的右側" },
			{ value = "bar", label = "疊在計量條上靠右" },
			{ value = "outside", label = "計量條右側外面" },
		}, Appearance.NUMBER_POSITIONS)
	end)

	it("每一種數字位置的擺法都不同", function()
		local seen = {}
		for _, choice in ipairs(Appearance.NUMBER_POSITIONS) do
			local placement = private.Layout.numberPlacement(choice.value, 104)
			local key = table.concat({ placement.valuePoint, placement.nameRight, placement.barRight }, " ")
			assert.is_nil(seen[key])
			seen[key] = true
		end
	end)
end)
