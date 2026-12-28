-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

describe("取字入口", function()
	local environment, Locale

	before_each(function()
		environment = Environment.new()
		environment:install()
		local private = {}
		assert(loadfile("Core/Locale.lua"))("Rigel", private)
		Locale = private.Locale
		Locale.register("zhTW", { first = "甲", second = "乙" })
	end)

	after_each(function()
		environment:uninstall()
	end)

	it("遊戲語言沒有字串表時取基準表的字", function()
		environment.locale = "enUS"
		assert.are.equal("甲", Locale.text("first"))
	end)

	it("遊戲語言有字串表時先取它，缺的鍵退回基準表", function()
		Locale.register("enUS", { first = "one" })
		environment.locale = "enUS"
		assert.are.equal("one", Locale.text("first"))
		assert.are.equal("乙", Locale.text("second"))
	end)

	it("呼叫當下才讀遊戲語言", function()
		Locale.register("enUS", { first = "one" })
		assert.are.equal("甲", Locale.text("first"))
		environment.locale = "enUS"
		assert.are.equal("one", Locale.text("first"))
	end)

	it("查不到的鍵回傳鍵名", function()
		assert.are.equal("noSuchKey", Locale.text("noSuchKey"))
		environment.locale = "enUS"
		assert.are.equal("noSuchKey", Locale.text("noSuchKey"))
	end)

	it("沒有 GetLocale 時取基準表的字", function()
		_G.GetLocale = nil
		assert.are.equal("甲", Locale.text("first"))
	end)

	it("同一個語言再登記一次會整張換掉", function()
		Locale.register("zhTW", { first = "丙" })
		assert.are.equal("丙", Locale.text("first"))
		assert.are.equal("second", Locale.text("second"))
	end)
end)

-- toc 列出的檔，照載入順序。
local function loadedFiles()
	local files = {}
	for rawLine in io.lines("Rigel.toc") do
		local line = string.match(rawLine, "^%s*(.-)%s*$")
		if line ~= "" and string.sub(line, 1, 1) ~= "#" then
			files[#files + 1] = line
		end
	end
	return files
end

local function isStringTable(path)
	return string.match(path, "^Locales/") ~= nil
end

-- 字串表以外的原始碼。
local function sourceFiles()
	local files = {}
	for _, path in ipairs(loadedFiles()) do
		if not isStringTable(path) then
			files[#files + 1] = path
		end
	end
	return files
end

-- 去掉行尾註解；雙引號字串裡的 `--` 不算註解。
local function code(line)
	local quoted, index = false, 1
	while index <= #line do
		local character = string.sub(line, index, index)
		if quoted and character == "\\" then
			index = index + 1
		elseif character == '"' then
			quoted = not quoted
		elseif not quoted and string.sub(line, index, index + 1) == "--" then
			return string.sub(line, 1, index - 1)
		end
		index = index + 1
	end
	return line
end

-- U+3400 到 U+9FFF 的 UTF-8 前兩個位元組；標點不在這個範圍。
local function hasChinese(text)
	for first, second in string.gmatch(text, "([\227-\233])([\128-\191])") do
		if string.byte(first) > 227 or string.byte(second) >= 144 then
			return true
		end
	end
	return false
end

-- 基準表的內容與它登記的語言代碼。
local function baseStrings()
	local registered, language
	local private = {
		Locale = {
			register = function(name, strings)
				language, registered = name, strings
			end,
		},
	}
	assert(loadfile("Locales/zhTW.lua"))("Rigel", private)
	return registered, language
end

describe("原始碼裡的字", function()
	it("用到的鍵與基準表的鍵完全相同", function()
		local base = baseStrings()
		local used, problems = {}, {}
		for _, path in ipairs(sourceFiles()) do
			local number = 0
			for rawLine in io.lines(path) do
				number = number + 1
				local line = code(rawLine)
				for key in string.gmatch(line, 'localize%("(%w+)"%)') do
					used[key] = true
					if not base[key] then
						problems[#problems + 1] = path .. ":" .. number .. " 基準表沒有 " .. key
					end
				end
			end
		end
		for key in pairs(base) do
			if not used[key] then
				problems[#problems + 1] = "沒有人用 " .. key
			end
		end
		assert.are.same({}, problems)
		assert.is_not_nil(next(used))
	end)

	it("取字一律寫成 localize 加鍵的字串常值，掃描才看得到", function()
		local problems = {}
		for _, path in ipairs(sourceFiles()) do
			local number = 0
			for rawLine in io.lines(path) do
				number = number + 1
				local rest = string.match(code(rawLine), "^%s*(.-)%s*$")
				if rest == "local localize = private.Locale.text" or path == "Core/Locale.lua" then
					rest = ""
				end
				rest = string.gsub(rest, 'localize%("%w+"%)', "")
				if string.find(rest, "localize", 1, true) or string.find(rest, "Locale", 1, true) then
					problems[#problems + 1] = path .. ":" .. number .. " 取字的寫法掃描不到"
				end
			end
		end
		assert.are.same({}, problems)
	end)

	it("載入順序是入口、字串表、用字的檔", function()
		local stage, problems = 0, {}
		for _, path in ipairs(loadedFiles()) do
			if path == "Core/Locale.lua" then
				stage = 1
			elseif isStringTable(path) then
				if stage ~= 1 then
					problems[#problems + 1] = path
				end
			else
				for line in io.lines(path) do
					if string.find(code(line), "localize", 1, true) then
						stage = stage == 1 and 2 or stage
						if stage ~= 2 then
							problems[#problems + 1] = path
						end
						break
					end
				end
			end
		end
		assert.are.same({}, problems)
		assert.are.equal(2, stage)
	end)

	it("基準表登記時用的語言代碼是 Locale.BASE", function()
		local private = {}
		assert(loadfile("Core/Locale.lua"))("Rigel", private)
		local _, language = baseStrings()
		assert.are.equal(private.Locale.BASE, language)
	end)

	it("字串表以外的程式沒有中文字串常值", function()
		local found = {}
		for _, path in ipairs(sourceFiles()) do
			local number = 0
			for line in io.lines(path) do
				number = number + 1
				if hasChinese(code(line)) then
					found[#found + 1] = path .. ":" .. number
				end
			end
		end
		assert.are.same({}, found)
	end)

	it("掃描看得到字串常值、不看註解與標點", function()
		assert.is_true(hasChinese(code('local label = "-- 木框"')))
		assert.is_false(hasChinese(code('local label = "a" -- 木框')))
		assert.is_false(hasChinese(code('local separator = "："')))
	end)
end)
