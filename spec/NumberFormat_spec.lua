-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

local function load()
	local private = {}
	for _, path in ipairs({ "Core/Readability.lua", "Core/NumberFormat.lua" }) do
		assert(loadfile(path))("Rigel", private)
	end
	return private.NumberFormat
end

local function refuse()
	error("拒收")
end

describe("NumberFormat", function()
	local environment, NumberFormat

	before_each(function()
		environment = Environment.new()
		environment:install()
		NumberFormat = load()
	end)

	after_each(function()
		environment:uninstall()
	end)

	it("三種格式的值固定", function()
		assert.are.equal(1, NumberFormat.GAME_DEFAULT)
		assert.are.equal(2, NumberFormat.THOUSANDS)
		assert.are.equal(3, NumberFormat.FULL)
	end)

	it("三種格式各走對應的遊戲函式，不認得的格式跟著遊戲語言", function()
		assert.are.equal("預設:1500", NumberFormat.format(1500, NumberFormat.GAME_DEFAULT))
		assert.are.equal("1.5K", NumberFormat.format(1500, NumberFormat.THOUSANDS))
		assert.are.equal("完整:1500", NumberFormat.format(1500.7, NumberFormat.FULL))
		assert.are.equal("預設:1500", NumberFormat.format(1500, 9))
	end)

	it("總量與每秒各用一組斷點，換位的邊界正確", function()
		local cases = {
			{ 1, "1", "1" },
			{ 950, "950", "950" },
			{ 999, "999", "999" },
			{ 1000, "1.0K", "1.0K" },
			{ 1234, "1.2K", "1.2K" },
			{ 9999, "9.9K", "9.9K" },
			{ 10000, "10K", "10.0K" },
			{ 12345, "12K", "12.3K" },
			{ 999999, "999K", "999.9K" },
			{ 1000000, "1.00M", "1.00M" },
			{ 12345678, "12.34M", "12.34M" },
			{ 999999999, "999.99M", "999.99M" },
			{ 1234567890, "1.23B", "1.23B" },
		}
		for _, case in ipairs(cases) do
			assert.are.equal(case[2], NumberFormat.format(case[1], NumberFormat.THOUSANDS))
			assert.are.equal(case[3], NumberFormat.format(case[1], NumberFormat.THOUSANDS, true))
		end
	end)

	it("一千以下取整數、不四捨五入", function()
		assert.are.equal("999", NumberFormat.format(999.9, NumberFormat.THOUSANDS))
		assert.are.equal("999", NumberFormat.format(999.9, NumberFormat.THOUSANDS, true))
		assert.are.equal("0", NumberFormat.format(0.4, NumberFormat.THOUSANDS, true))
	end)

	it("斷點由大到小，縮寫是字面的 K、M、B", function()
		NumberFormat.format(1, NumberFormat.THOUSANDS)
		NumberFormat.format(1, NumberFormat.THOUSANDS, true)
		for _, breakpoints in ipairs(environment.configurations) do
			for index, step in ipairs(breakpoints) do
				assert.is_false(step.abbreviationIsGlobal)
				assert.is_true(index == 1 or breakpoints[index - 1].breakpoint > step.breakpoint)
			end
		end
	end)

	it("兩組設定各只建一次", function()
		for _ = 1, 3 do
			NumberFormat.format(1500, NumberFormat.THOUSANDS)
			NumberFormat.format(1500, NumberFormat.THOUSANDS, true)
		end
		assert.are.equal(2, #environment.configurations)
	end)

	it("建不出設定時跟著遊戲語言，之後不再試", function()
		local attempts = 0
		_G.CreateAbbreviateConfig = function()
			attempts = attempts + 1
			error("拒收")
		end
		assert.are.equal("預設:1500", NumberFormat.format(1500, NumberFormat.THOUSANDS))
		assert.are.equal("預設:1500", NumberFormat.format(1500, NumberFormat.THOUSANDS))
		assert.are.equal(1, attempts)
	end)

	it("沒有建立設定的函式時跟著遊戲語言", function()
		_G.CreateAbbreviateConfig = nil
		assert.are.equal("預設:1500", NumberFormat.format(1500, NumberFormat.THOUSANDS))
	end)

	it("遊戲函式拒收時退回跟著遊戲語言", function()
		_G.BreakUpLargeNumbers = refuse
		assert.are.equal("預設:1500", NumberFormat.format(1500, NumberFormat.FULL))
		local abbreviate = _G.AbbreviateNumbers
		_G.AbbreviateNumbers = function(value, options)
			if options then
				refuse()
			end
			return abbreviate(value)
		end
		assert.are.equal("預設:1500", NumberFormat.format(1500, NumberFormat.THOUSANDS))
	end)

	it("受限制的值原樣交給該格式的遊戲函式，回傳的字串同樣受限制", function()
		local cases = {
			{ NumberFormat.GAME_DEFAULT, false, "預設:12345.6" },
			{ NumberFormat.THOUSANDS, false, "12K" },
			{ NumberFormat.THOUSANDS, true, "12.3K" },
			{ NumberFormat.FULL, false, "完整:12345.6" },
		}
		for _, case in ipairs(cases) do
			local text = NumberFormat.format(Environment.secret(12345.6), case[1], case[2])
			assert.is_true(Environment.isSecret(text))
			assert.are.equal(case[3], Environment.reveal(text))
		end
	end)
end)
