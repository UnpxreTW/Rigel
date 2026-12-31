-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

local DAMAGE_DONE = 0
local INTERRUPTS = 5
local DISPELS = 6
local DAMAGE_TAKEN = 7

describe("Breakdown", function()
	local environment, private

	before_each(function()
		environment = Environment.new()
		environment:install()
		private = {}
		local paths = {
			"Core/Readability.lua",
			"Core/Client.lua",
			"Core/Locale.lua",
			"Locales/zhTW.lua",
			"Core/DamageTypes.lua",
			"Core/Presentation.lua",
			"Core/Breakdown.lua",
		}
		for _, path in ipairs(paths) do
			assert(loadfile(path))("Rigel", private)
		end
	end)

	after_each(function()
		environment:uninstall()
	end)

	local function lines(data, typeValue)
		return private.Breakdown.lines(data, private.DamageTypes.find(typeValue or DAMAGE_DONE))
	end

	local function manySpells(count)
		local spells = {}
		for index = 1, count do
			spells[index] = { spellID = index, totalAmount = 4, amountPerSecond = 1, creatureName = "" }
		end
		return { totalAmount = 100, combatSpells = spells }
	end

	-- 只有一個技能，對方單位的欄位由參數決定。
	local function withDetails(details)
		local spell = { spellID = 1, totalAmount = 50, amountPerSecond = 5, combatSpellDetails = details }
		return { totalAmount = 100, combatSpells = { spell } }
	end

	it("照遊戲的順序列出數字與占自己總量的百分比，召喚物打的帶名字", function()
		local data = {
			totalAmount = 400,
			combatSpells = {
				{ spellID = 7, totalAmount = 100, amountPerSecond = 10, creatureName = "" },
				{ spellID = 8, totalAmount = 300, amountPerSecond = 30, creatureName = "小鬼" },
			},
		}
		assert.are.same({
			{ spellID = 7, amount = 100, perSecond = 10, percentage = 25 },
			{ spellID = 8, amount = 300, perSecond = 30, percentage = 75, creatureName = "小鬼" },
		}, lines(data))
	end)

	it("最多列 19 個技能，沒列出的受限制也不影響", function()
		local data = manySpells(25)
		data.combatSpells[20].totalAmount = Environment.secret(4)
		local shown = lines(data)
		assert.are.equal(19, #shown)
		assert.are.equal(19, shown[19].spellID)
	end)

	it("斷法與驅散沒有每秒值", function()
		for _, typeValue in ipairs({ INTERRUPTS, DISPELS }) do
			local line = lines(manySpells(1), typeValue)[1]
			assert.is_nil(line.perSecond)
			assert.are.equal(4, line.amount)
		end
	end)

	it("總量為 0 時沒有百分比", function()
		local data = manySpells(1)
		data.totalAmount = 0
		assert.is_nil(lines(data)[1].percentage)
	end)

	it("對方是玩家時名字拿掉伺服器名，並帶職業", function()
		local details = { unitName = "甲-伺服器", unitClassFilename = "MAGE", isMob = false, isPet = false }
		assert.are.same({
			{
				spellID = 1,
				amount = 50,
				perSecond = 5,
				percentage = 50,
				unitName = "甲",
				unitClassFilename = "MAGE",
			},
		}, lines(withDetails(details), DAMAGE_TAKEN))
	end)

	it("對方是生物或寵物，或分不出是不是玩家時，名字不動", function()
		for _, flags in ipairs({ { true, false }, { false, true }, { false, nil }, { nil, false } }) do
			local details = { unitName = "甲-乙", unitClassFilename = "", isMob = flags[1], isPet = flags[2] }
			assert.are.equal("甲-乙", lines(withDetails(details), DAMAGE_TAKEN)[1].unitName)
		end
		-- 用 false 扮演受限制值，一次只有一個旗標受限制；沒先確認讀得到就拿來比較的話，名字會被切短。
		for _, restricted in ipairs({ 1, 2 }) do
			local asked = 0
			_G.issecretvalue = function(value)
				if value ~= false then
					return false
				end
				asked = asked + 1
				return asked == restricted
			end
			local details = { unitName = "甲-乙", unitClassFilename = "", isMob = false, isPet = false }
			assert.are.equal("甲-乙", lines(withDetails(details), DAMAGE_TAKEN)[1].unitName)
		end
	end)

	it("沒有對方單位時，不帶名字與職業", function()
		for _, details in ipairs({ {}, { unitName = "", unitClassFilename = "" } }) do
			local line = lines(withDetails(details))[1]
			assert.is_nil(line.unitName)
			assert.is_nil(line.unitClassFilename)
		end
	end)

	it("數字、名字或職業有一個受限制，就整份不給", function()
		for _, key in ipairs({ "spellID", "totalAmount", "amountPerSecond", "creatureName", "combatSpellDetails" }) do
			local data = manySpells(3)
			data.combatSpells[2][key] = Environment.secret(1)
			assert.is_nil(lines(data), key)
		end
		for _, key in ipairs({ "unitName", "unitClassFilename" }) do
			local details = { unitName = "甲", unitClassFilename = "MAGE", isMob = false, isPet = false }
			details[key] = Environment.secret("甲")
			assert.is_nil(lines(withDetails(details)), key)
		end
		-- 總量另外檢查型別，替身不是數字就會被擋下，所以改用數字扮演受限制值。
		_G.issecretvalue = function(value)
			return value == 100
		end
		assert.is_nil(lines(manySpells(3)))
	end)

	it("沒有資料、沒有技能或沒有總量時回傳 nil", function()
		assert.is_nil(lines(nil))
		assert.is_nil(lines({ totalAmount = 1 }))
		assert.is_nil(lines({ totalAmount = 1, combatSpells = {} }))
		assert.is_nil(lines({ combatSpells = manySpells(1).combatSpells }))
	end)
end)
