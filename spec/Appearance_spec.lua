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

	it("數字位置有三種，代號與名稱固定", function()
		assert.are.same({
			{ value = "name", label = "名字那一行的右側" },
			{ value = "bar", label = "疊在計量條上靠右" },
			{ value = "outside", label = "計量條右側外面" },
		}, private.Appearance.NUMBER_POSITIONS)
	end)

	it("每一種數字位置的擺法都不同", function()
		local seen = {}
		for _, choice in ipairs(private.Appearance.NUMBER_POSITIONS) do
			local placement = private.Layout.numberPlacement(choice.value, 104)
			local key = table.concat({ placement.valuePoint, placement.nameRight, placement.barRight }, " ")
			assert.is_nil(seen[key])
			seen[key] = true
		end
	end)
end)
