-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

local function load()
	local private = {}
	local paths = {
		"Core/Readability.lua",
		"Core/Client.lua",
		"Core/Locale.lua",
		"Locales/zhTW.lua",
		"Core/DamageTypes.lua",
		"Core/Ranking.lua",
		"Core/NumberFormat.lua",
		"Core/Presentation.lua",
	}
	for _, path in ipairs(paths) do
		assert(loadfile(path))("Rigel", private)
	end
	return private
end

local function plain(value)
	return value
end

local function session(wrap)
	return {
		maxAmount = wrap(300),
		totalAmount = wrap(400),
		combatSources = {
			{ totalAmount = wrap(300), amountPerSecond = wrap(30), deathTimeSeconds = wrap(75), isLocalPlayer = false },
			{ totalAmount = wrap(100), amountPerSecond = wrap(10), deathTimeSeconds = wrap(-1), isLocalPlayer = true },
		},
	}
end

describe("Presentation", function()
	local environment, private, Presentation

	before_each(function()
		environment = Environment.new()
		environment:install()
		private = load()
		Presentation = private.Presentation
	end)

	after_each(function()
		environment:uninstall()
	end)

	local function build(data, typeValue, rowCount, keepSelf)
		return Presentation.build(data, private.DamageTypes.find(typeValue), rowCount or 5, keepSelf)
	end

	it("值讀得到時，每列有名次、條長與百分比", function()
		local data = session(plain)
		local rows, restricted = build(data, 0)
		assert.is_false(restricted)
		assert.are.same({
			{
				rank = 1,
				source = data.combatSources[1],
				barMaximum = 300,
				barValue = 300,
				amount = 300,
				secondary = 30,
				percentage = 75,
			},
			{
				rank = 2,
				source = data.combatSources[2],
				barMaximum = 300,
				barValue = 100,
				amount = 100,
				secondary = 10,
				percentage = 25,
			},
		}, rows)
	end)

	it("值受限制時原樣留在列的資料裡，沒有百分比，並回報還讀不到", function()
		local data = session(Environment.secret)
		local rows, restricted = build(data, 0)
		assert.is_true(restricted)
		assert.is_nil(rows[1].percentage)
		assert.are.equal(data.maxAmount, rows[1].barMaximum)
		assert.are.equal(data.combatSources[1].totalAmount, rows[1].barValue)
		assert.are.equal(data.combatSources[1].totalAmount, rows[1].amount)
		assert.are.equal(data.combatSources[1].amountPerSecond, rows[1].secondary)
	end)

	it("只有一個值受限制也算還讀不到", function()
		for _, key in ipairs({ "totalAmount", "amountPerSecond" }) do
			local data = session(plain)
			data.combatSources[2][key] = Environment.secret(1)
			local rows, restricted = build(data, 0)
			assert.is_true(restricted)
			assert.are.equal(75, rows[1].percentage)
			assert.is_nil(rows[2].percentage)
		end
		local data = session(plain)
		data.totalAmount = Environment.secret(400)
		assert.is_true(select(2, build(data, 0)))
	end)

	it("每秒類型的主要數字是每秒值，條長仍用總量", function()
		local rows = build(session(plain), 1)
		assert.are.equal(30, rows[1].amount)
		assert.is_true(rows[1].amountIsPerSecond)
		assert.is_nil(rows[1].secondary)
		assert.are.equal(300, rows[1].barValue)
	end)

	it("各類型的欄：傷害三欄，每秒類型與斷法兩欄", function()
		local function columns(typeValue, showSecondary)
			return Presentation.columns(build(session(plain), typeValue)[1], 1, showSecondary)
		end
		assert.are.same({ "預設:300", "預設:30", "75%" }, columns(0, true))
		assert.are.same({ "預設:300", "75%" }, columns(0, false))
		assert.are.same({ "預設:30", "75%" }, columns(1, true))
		assert.are.same({ "預設:300", "75%" }, columns(5, true))
	end)

	it("值受限制時各欄的字同樣受限制，少百分比那一欄", function()
		local row = build(session(Environment.secret), 0)[1]
		for format, expected in ipairs({ { "預設:300", "預設:30" }, { "300", "30" }, { "完整:300", "完整:30" } }) do
			local columns = Presentation.columns(row, format, true)
			assert.are.equal(2, #columns)
			assert.are.equal(expected[1], Environment.reveal(columns[1]))
			assert.are.equal(expected[2], Environment.reveal(columns[2]))
		end
	end)

	it("數字與格式化的結果都不判真假", function()
		-- 受限制值的替身攔不到判真假，改用 false 扮演：被判過真假，那一欄就會不見。
		private.NumberFormat.format = plain
		assert.are.same({ false, false }, Presentation.columns({ amount = false, secondary = false }, 1, true))
	end)

	it("總量與每秒各用各的斷點，每秒類型的主要數字也用每秒那一組", function()
		local data = session(plain)
		data.totalAmount = 12345
		data.combatSources = { { totalAmount = 12345, amountPerSecond = 12345, isLocalPlayer = true } }
		assert.are.same({ "12K", "12.3K", "100%" }, Presentation.columns(build(data, 0)[1], 2, true))
		assert.are.same({ "12.3K", "100%" }, Presentation.columns(build(data, 1)[1], 2, true))
	end)

	it("百分比不帶小數", function()
		for percentage, shown in pairs({ [3.04] = "3%", [12.6] = "13%", [100] = "100%" }) do
			assert.are.same({ "500", shown }, Presentation.columns({ amount = 500, percentage = percentage }, 2, true))
		end
	end)

	it("死亡紀錄的計量條一律是滿的，只有死亡時間一欄；沒有時間或讀不到時留白", function()
		local rows, restricted = build(session(plain), 9)
		assert.is_false(restricted)
		assert.are.equal(1, rows[1].barMaximum)
		assert.are.equal(1, rows[1].barValue)
		assert.are.same({ "1:15" }, Presentation.columns(rows[1], 1, true))
		assert.are.same({}, Presentation.columns(rows[2], 1, true))
		rows, restricted = build(session(Environment.secret), 9)
		assert.is_true(restricted)
		assert.are.same({}, Presentation.columns(rows[1], 1, true))
	end)

	it("時間寫成分與秒，秒補滿兩位、捨去小數", function()
		assert.are.equal("0:00", Presentation.clockText(0))
		assert.are.equal("0:09", Presentation.clockText(9.9))
		assert.are.equal("61:01", Presentation.clockText(3661))
	end)

	it("總量為 0 時沒有百分比；沒有資料時沒有列", function()
		local data = session(plain)
		data.totalAmount = 0
		assert.is_nil(build(data, 0)[1].percentage)
		for _, empty in ipairs({ false, {}, { combatSources = {} } }) do
			local rows, restricted = build(empty or nil, 0)
			assert.are.same({}, rows)
			assert.is_false(restricted)
		end
	end)

	it("自己不在前幾名時換到最後一列，除非選了不保留或類型不保留自己", function()
		local data = session(plain)
		for index = 1, 6 do
			data.combatSources[index] = { totalAmount = 1, amountPerSecond = 1, isLocalPlayer = index == 6 }
		end
		local function lastRank(typeValue, keepSelf)
			return build(data, typeValue, 3, keepSelf)[3].rank
		end
		assert.are.equal(6, lastRank(0, true))
		assert.are.equal(6, lastRank(0, nil))
		assert.are.equal(3, lastRank(0, false))
		assert.are.equal(3, lastRank(10, true))
	end)

	it("敵方承受傷害的列標明不畫圖示", function()
		assert.is_true(build(session(plain), 10)[1].suppressIcon)
		assert.is_nil(build(session(plain), 0)[1].suppressIcon)
	end)

	it("玩家名字拿掉最後一段伺服器名", function()
		local function name(given)
			return Presentation.sourceName({ name = given, sourceGUID = "Player-1" })
		end
		assert.are.equal("甲", name("甲"))
		assert.are.equal("甲", name("甲-伺服器"))
		assert.are.equal("甲-乙", name("甲-乙-伺服器"))
	end)

	it("空格後面的姓氏只在永恆版拿掉", function()
		local source = { name = "甲 王-伺服器", sourceGUID = "Player-1" }
		assert.are.equal("甲 王", Presentation.sourceName(source))
		environment.interfaceVersion = 16001
		assert.are.equal("甲", Presentation.sourceName(source))
	end)

	it("不是玩家，或識別碼讀不到時，名字不動", function()
		environment.interfaceVersion = 16001
		local function name(sourceGUID)
			return Presentation.sourceName({ name = "Scarlet Spellbinder-1", sourceGUID = sourceGUID })
		end
		assert.are.equal("Scarlet Spellbinder-1", name("Creature-Player-1"))
		assert.are.equal("Scarlet Spellbinder-1", name(nil))
		assert.are.equal("Scarlet Spellbinder-1", name(Environment.secret("Player-1")))
		-- 用一般字串扮演受限制值，讀過識別碼就看得出來。
		_G.issecretvalue = function(value)
			return value == "Player-1"
		end
		assert.are.equal("Scarlet Spellbinder-1", name("Player-1"))
	end)

	it("名字受限制時原樣回傳", function()
		local secret = Environment.secret("甲-伺服器")
		assert.are.equal(secret, Presentation.sourceName({ name = secret, sourceGUID = "Player-1" }))
		-- 用一般字串扮演受限制值，切過字就看得出來。
		_G.issecretvalue = function(value)
			return value == "甲-伺服器"
		end
		assert.are.equal("甲-伺服器", Presentation.sourceName({ name = "甲-伺服器", sourceGUID = "Player-1" }))
	end)
end)
