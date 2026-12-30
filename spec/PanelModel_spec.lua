-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

describe("PanelModel", function()
	local environment, private

	before_each(function()
		environment = Environment.new()
		environment:install()
		private = {}
		local paths = {
			"Core/Locale.lua",
			"Locales/zhTW.lua",
			"Core/DamageTypes.lua",
			"Core/Sessions.lua",
			"Core/PanelModel.lua",
		}
		for _, path in ipairs(paths) do
			assert(loadfile(path))("Rigel", private)
		end
	end)

	after_each(function()
		environment:uninstall()
	end)

	it("統計類型列全部十一種，常用的在前，現在這一種打勾", function()
		local types = private.PanelModel.build(2, private.Sessions.CURRENT, {}).types
		local names, checked = {}, {}
		for index, item in ipairs(types) do
			names[index] = item.text
			if item.checked then
				checked[#checked + 1] = item.damageType
			end
			assert.are.equal(private.DamageTypes.find(item.damageType).icon, item.icon)
		end
		assert.are.same({
			"輸出傷害",
			"造成治療",
			"斷法",
			"驅散",
			"承受傷害",
			"敵方承受傷害",
			"每秒傷害",
			"每秒治療",
			"吸收",
			"可避免的傷害",
			"死亡",
		}, names)
		assert.are.same({ 2 }, checked)
	end)

	it("場次先列目前這場與整場，再來是遊戲列出的各場，現在這一場打勾", function()
		local available = { { sessionID = 7, name = "首領" }, { sessionID = 8, name = "" } }
		local sessions = private.PanelModel.build(0, { sessionID = 8 }, available).sessions
		assert.are.same({
			{ text = "目前這場", selection = private.Sessions.CURRENT, checked = false },
			{ text = "整場", selection = private.Sessions.OVERALL, checked = false },
			{ text = "首領", selection = { sessionID = 7 }, checked = false },
			{ text = "戰鬥 8", selection = { sessionID = 8 }, checked = true },
		}, sessions)
		assert.is_true(private.PanelModel.build(0, private.Sessions.OVERALL, {}).sessions[2].checked)
	end)

	it("目前這場與整場優先用遊戲內建的字", function()
		_G.DAMAGE_METER_CURRENT_SESSION, _G.DAMAGE_METER_OVERALL_SESSION = "內建目前", "內建整場"
		local sessions = private.PanelModel.build(0, private.Sessions.CURRENT, {}).sessions
		assert.are.equal("內建目前", sessions[1].text)
		assert.are.equal("內建整場", sessions[2].text)
	end)

	it("清除那一項寫明兩個列表一起", function()
		local content = private.PanelModel.build(0, private.Sessions.CURRENT, {})
		assert.are.equal("清除全部戰鬥資料（兩個列表一起）", content.clearText)
	end)
end)
