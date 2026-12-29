-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

describe("Sessions", function()
	local environment, Sessions, calls

	-- 記下呼叫的函式與參數，回傳的內容標明是哪個函式；編號 99 當作不存在的場次，會拋錯。
	local function meter(available)
		local function record(name)
			return function(...)
				calls[#calls + 1] = { name, ... }
				assert(select(1, ...) ~= 99, "沒有這一場")
				return { from = name }
			end
		end
		return {
			GetCombatSessionFromID = record("FromID"),
			GetCombatSessionFromType = record("FromType"),
			GetCombatSessionSourceFromID = record("SourceFromID"),
			GetCombatSessionSourceFromType = record("SourceFromType"),
			GetAvailableCombatSessions = function()
				return available
			end,
		}
	end

	before_each(function()
		environment = Environment.new()
		environment:install()
		local private = {}
		for _, path in ipairs({ "Core/Locale.lua", "Locales/zhTW.lua", "Core/Sessions.lua" }) do
			assert(loadfile(path))("Rigel", private)
		end
		Sessions, calls = private.Sessions, {}
		_G.C_DamageMeter = meter({ { sessionID = 4, name = "首領" }, { sessionID = 5, name = "" } })
	end)

	after_each(function()
		environment:uninstall()
	end)

	it("每個列表各記各的，沒選過就是目前這場，重設後全部回到目前這場", function()
		assert.are.equal(Sessions.CURRENT, Sessions.get("first"))
		Sessions.set("first", Sessions.OVERALL)
		Sessions.set("second", { sessionID = 4 })
		assert.are.equal(Sessions.OVERALL, Sessions.get("first"))
		assert.are.equal(4, Sessions.get("second").sessionID)
		Sessions.reset()
		assert.are.equal(Sessions.CURRENT, Sessions.get("first"))
		assert.are.equal(Sessions.CURRENT, Sessions.get("second"))
	end)

	it("目前這場與整場用類型分，指定的場次用編號分", function()
		assert.is_true(Sessions.isSame({ sessionID = 4 }, { sessionID = 4 }))
		assert.is_false(Sessions.isSame({ sessionID = 4 }, { sessionID = 5 }))
		assert.is_false(Sessions.isSame(Sessions.CURRENT, Sessions.OVERALL))
		assert.is_false(Sessions.isSame(Sessions.CURRENT, { sessionID = 1 }))
	end)

	it("依選擇向遊戲讀：目前這場是 1、整場是 0，指定的場次用編號", function()
		assert.are.equal("FromType", Sessions.fetch("first", 2).from)
		assert.are.equal("SourceFromType", Sessions.fetchSource("first", 2, "Player-1", 7).from)
		Sessions.set("first", Sessions.OVERALL)
		Sessions.fetch("first", 2)
		Sessions.fetchSource("first", 2, "Player-1", 7)
		Sessions.set("first", { sessionID = 4 })
		Sessions.fetch("first", 2)
		Sessions.fetchSource("first", 2, "Player-1", 7)
		assert.are.same({
			{ "FromType", 1, 2 },
			{ "SourceFromType", 1, 2, "Player-1", 7 },
			{ "FromType", 0, 2 },
			{ "SourceFromType", 0, 2, "Player-1", 7 },
			{ "FromID", 4, 2 },
			{ "SourceFromID", 4, 2, "Player-1", 7 },
		}, calls)
	end)

	it("遊戲函式拋錯時沒有資料", function()
		Sessions.set("first", { sessionID = 99 })
		assert.is_nil(Sessions.fetch("first", 0))
		assert.is_nil(Sessions.fetchSource("first", 0, "Player-1", nil))
	end)

	it("客戶端沒有傷害統計時都沒有資料，也不報錯", function()
		_G.C_DamageMeter = nil
		assert.is_nil(Sessions.fetch("first", 0))
		assert.is_nil(Sessions.fetchSource("first", 0, "Player-1", nil))
		assert.are.same({}, Sessions.available())
		Sessions.set("first", { sessionID = 4 })
		assert.is_false(Sessions.dropMissing("first"))
		assert.are.equal(4, Sessions.get("first").sessionID)
		assert.is_nil(Sessions.titleSuffix("first"))
	end)

	it("場次清單照遊戲回傳的；讀不到或不是清單時是空的", function()
		assert.are.equal(2, #Sessions.available())
		_G.C_DamageMeter.GetAvailableCombatSessions = function()
			return nil
		end
		assert.are.same({}, Sessions.available())
		_G.C_DamageMeter.GetAvailableCombatSessions = function()
			error("拒絕")
		end
		assert.are.same({}, Sessions.available())
	end)

	it("場次名稱空白時寫編號，優先用遊戲內建的字；有長度時附在後面", function()
		assert.are.equal("首領", Sessions.label({ sessionID = 3, name = "首領", durationSeconds = 65 }))
		_G.SecondsToClock = function(seconds)
			return seconds .. "秒"
		end
		assert.are.equal("首領 [65秒]", Sessions.label({ sessionID = 3, name = "首領", durationSeconds = 65 }))
		assert.are.equal("戰鬥 3", Sessions.label({ sessionID = 3, name = "" }))
		assert.are.equal("戰鬥 3", Sessions.label({ sessionID = 3 }))
		_G.DAMAGE_METER_COMBAT_NUMBER = "內建 %d"
		assert.are.equal("內建 3", Sessions.label({ sessionID = 3, name = "" }))
	end)

	it("標頭附場次名稱；目前這場與不在清單裡的不附", function()
		assert.is_nil(Sessions.titleSuffix("first"))
		Sessions.set("first", Sessions.OVERALL)
		assert.are.equal("整場", Sessions.titleSuffix("first"))
		_G.DAMAGE_METER_OVERALL_SESSION = "內建整場"
		assert.are.equal("內建整場", Sessions.titleSuffix("first"))
		Sessions.set("first", { sessionID = 5 })
		assert.are.equal("戰鬥 5", Sessions.titleSuffix("first"))
		Sessions.set("first", { sessionID = 6 })
		assert.is_nil(Sessions.titleSuffix("first"))
	end)

	describe("選定的場次不在清單裡", function()
		local function miss(times)
			local found = {}
			for index = 1, times do
				found[index] = Sessions.dropMissing("first")
			end
			return found
		end

		it("連續三次才回到目前這場", function()
			Sessions.set("first", { sessionID = 9 })
			assert.are.same({ true, true }, miss(2))
			assert.are.equal(9, Sessions.get("first").sessionID)
			assert.are.same({ false }, miss(1))
			assert.are.equal(Sessions.CURRENT, Sessions.get("first"))
		end)

		it("中間找到一次就從頭算；還在清單裡的不動", function()
			Sessions.set("first", { sessionID = 4 })
			_G.C_DamageMeter = meter({})
			assert.are.same({ true, true }, miss(2))
			_G.C_DamageMeter = meter({ { sessionID = 4 } })
			assert.are.same({ false }, miss(1))
			_G.C_DamageMeter = meter({})
			assert.are.same({ true, true }, miss(2))
			assert.are.equal(4, Sessions.get("first").sessionID)
		end)

		it("重新選場次或全部重設後從頭算", function()
			for _, restart in ipairs({ function() end, Sessions.reset }) do
				Sessions.set("first", { sessionID = 9 })
				miss(2)
				restart()
				Sessions.set("first", { sessionID = 9 })
				assert.are.same({ true, true, false }, miss(3))
			end
		end)

		it("清單讀不到的那一次不計；各列表分開計；沒指定場次的不檢查", function()
			Sessions.set("first", { sessionID = 9 })
			Sessions.set("second", { sessionID = 9 })
			miss(2)
			local list = _G.C_DamageMeter.GetAvailableCombatSessions
			_G.C_DamageMeter.GetAvailableCombatSessions = function()
				error("拒絕")
			end
			assert.are.same({ false }, miss(1))
			_G.C_DamageMeter.GetAvailableCombatSessions = function()
				return nil
			end
			assert.are.same({ false }, miss(1))
			_G.C_DamageMeter.GetAvailableCombatSessions = list
			assert.is_true(Sessions.dropMissing("second"))
			assert.are.equal(9, Sessions.get("first").sessionID)
			Sessions.set("first", Sessions.OVERALL)
			assert.are.same({ false, false, false }, miss(3))
			assert.are.equal(Sessions.OVERALL, Sessions.get("first"))
		end)
	end)
end)
