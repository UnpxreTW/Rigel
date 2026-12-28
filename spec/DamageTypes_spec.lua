-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local function load()
	local private = {}
	for _, path in ipairs({ "Core/Locale.lua", "Locales/zhTW.lua", "Core/DamageTypes.lua" }) do
		assert(loadfile(path))("Rigel", private)
	end
	return private.DamageTypes
end

describe("DamageTypes", function()
	local DamageTypes = load()

	it("列舉值 0 到 10 各自對應到正確的名稱", function()
		local names = {}
		for value = 0, 10 do
			names[value + 1] = DamageTypes.nameOf(DamageTypes.find(value))
		end
		assert.are.equal(11, #DamageTypes.ORDERED)
		assert.are.same({
			"輸出傷害",
			"每秒傷害",
			"造成治療",
			"每秒治療",
			"吸收",
			"斷法",
			"驅散",
			"承受傷害",
			"可避免的傷害",
			"死亡",
			"敵方承受傷害",
		}, names)
	end)

	it("查不到的列舉值回傳 nil", function()
		assert.is_nil(DamageTypes.find(11))
	end)

	it("吸收與可避免的傷害優先用遊戲內建字串", function()
		_G.DAMAGE_METER_TYPE_ABSORBS = "內建吸收"
		_G.DAMAGE_METER_TYPE_AVOIDABLE_DAMAGE_TAKEN = "內建可避免"
		local absorbs = DamageTypes.nameOf(DamageTypes.find(4))
		local avoidable = DamageTypes.nameOf(DamageTypes.find(8))
		_G.DAMAGE_METER_TYPE_ABSORBS = nil
		_G.DAMAGE_METER_TYPE_AVOIDABLE_DAMAGE_TAKEN = nil
		assert.are.equal("內建吸收", absorbs)
		assert.are.equal("內建可避免", avoidable)
	end)
end)
