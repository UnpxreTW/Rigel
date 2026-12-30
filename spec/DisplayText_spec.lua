-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 畫面上的字串只用遊戲字型一定有的字。逐檔掃 toc 列出的原始碼裡的字串常值，之後加的字串自動被檢查。
--
-- Note: 中文只能寫在雙引號字串裡，寫在單引號字串或長字串裡也會被列出；以數字跳脫寫成的字、雙引號字串以外 `--` 之後的部分不檢查。

local ALLOWED_RANGES = {
	{ 0x0A, 0x0A },
	{ 0x20, 0x7E }, -- 英數字與半形符號
	{ 0x3400, 0x4DBF }, -- 中日韓文字擴充 A
	{ 0x4E00, 0x9FFF }, -- 中日韓文字
}

local ALLOWED_PUNCTUATION = { "，", "。", "、", "：", "；", "？", "！", "（", "）", "「", "」", "％" }

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"

local function codePoint(character)
	local first = string.byte(character, 1)
	if first < 128 then
		return first
	end
	local value = first % (first >= 240 and 8 or first >= 224 and 16 or 32)
	for index = 2, #character do
		value = value * 64 + string.byte(character, index) % 64
	end
	return value
end

local punctuation = {}
for _, character in ipairs(ALLOWED_PUNCTUATION) do
	punctuation[character] = true
end

local function isAllowed(character)
	if punctuation[character] then
		return true
	end
	local value = codePoint(character)
	for _, range in ipairs(ALLOWED_RANGES) do
		if value >= range[1] and value <= range[2] then
			return true
		end
	end
	return false
end

local function sourceFiles()
	local files = {}
	for rawLine in io.lines("Rigel.toc") do
		local line = string.match(rawLine, "^%s*(.-)%s*$")
		if line ~= "" and string.sub(line, 1, 1) ~= "#" then
			files[#files + 1] = line
		end
	end
	return files
end

---把不在允許集合內的字、以及雙引號字串與註解以外的非 ASCII 字加進 found，每筆帶檔名與行號。
local function scan(path, line, number, found)
	for text in string.gmatch(line, '"(.-)"') do
		for character in string.gmatch(text, CHARACTER) do
			if not isAllowed(character) then
				found[#found + 1] = path .. ":" .. number .. " " .. character
			end
		end
	end
	local rest = string.gsub(string.gsub(line, '"(.-)"', ""), "%-%-.*$", "")
	if string.find(rest, "[\128-\255]") then
		found[#found + 1] = path .. ":" .. number .. " 雙引號字串以外的字"
	end
end

describe("畫面字串", function()
	it("toc 列出的原始碼與插件說明只用允許的字", function()
		local found = {}
		for _, path in ipairs(sourceFiles()) do
			local number = 0
			for line in io.lines(path) do
				number = number + 1
				if not string.match(line, "^%s*%-%-") then
					scan(path, line, number, found)
				end
			end
		end
		local shownCount = 0
		for line in io.lines("Rigel.toc") do
			local shown = string.match(line, "^## Title: (.*)$")
				or string.match(line, "^## Notes: (.*)$")
				or string.match(line, "^## Notes%-zhTW: (.*)$")
			if shown then
				shownCount = shownCount + 1
				scan("Rigel.toc", '"' .. shown .. '"', 0, found)
			end
		end
		assert.are.same({}, found)
		assert.are.equal(3, shownCount)
	end)

	it("掃描抓得到間隔號", function()
		local found = {}
		scan("sample", 'title .. "上方・傷害"', 1, found)
		assert.are.same({ "sample:1 ・" }, found)
	end)

	it("單引號字串與長字串裡的中文會列出，行尾註解不會", function()
		local found = {}
		scan("sample", "title = '前往 \"上方\" ・ 傷害'", 1, found)
		scan("sample", "title = [[傷害]]", 2, found)
		scan("sample", 'title = "傷害" -- 註解・', 3, found)
		assert.are.same({ "sample:1 雙引號字串以外的字", "sample:2 雙引號字串以外的字" }, found)
	end)
end)
