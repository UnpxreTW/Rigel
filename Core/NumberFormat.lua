-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 數字格式。受限制的值要變成字串，只能靠遊戲自己的數字函式，所以三種格式都走遊戲函式。

---@type string, RigelNamespace
local _, private = ...

---@class RigelNumberFormat
local NumberFormat = {}
private.NumberFormat = NumberFormat

-- 三種格式的值會存進設定，定了就不改。
--
-- 跟著遊戲語言縮寫。
NumberFormat.GAME_DEFAULT = 1
-- 以 K、M、B 縮寫。
NumberFormat.THOUSANDS = 2
-- 完整數字。
NumberFormat.FULL = 3

local function breakpoint(threshold, abbreviation, significandDivisor, fractionDivisor)
	return {
		breakpoint = threshold,
		abbreviation = abbreviation,
		significandDivisor = significandDivisor,
		fractionDivisor = fractionDivisor,
		abbreviationIsGlobal = false,
	}
end

-- 由大到小。顯示值＝floor(原值 / significandDivisor) / fractionDivisor。
-- 一千以下也設斷點取整數（整除、不四捨五入）。比最小的斷點還小的值由遊戲函式決定怎麼寫。
local BREAKPOINTS = {
	total = {
		breakpoint(1000000000, "B", 10000000, 100),
		breakpoint(1000000, "M", 10000, 100),
		breakpoint(10000, "K", 1000, 1),
		breakpoint(1000, "K", 100, 10),
		breakpoint(1, "", 1, 1),
	},
	perSecond = {
		breakpoint(1000000000, "B", 10000000, 100),
		breakpoint(1000000, "M", 10000, 100),
		breakpoint(1000, "K", 100, 10),
		breakpoint(0.000001, "", 1, 1),
	},
}

-- 傳給 `AbbreviateNumbers` 的設定，各建一次重複使用；false＝這個客戶端做不出來。
local optionsByKind = {}

local function thousandsOptions(kind)
	if optionsByKind[kind] == nil then
		optionsByKind[kind] = false
		local create = _G.CreateAbbreviateConfig
		if create then
			-- pcall：遊戲函式不接受這組斷點時，退回跟著遊戲語言縮寫。
			local ok, config = pcall(create, BREAKPOINTS[kind])
			if ok and config then
				optionsByKind[kind] = { config = config }
			end
		end
	end
	return optionsByKind[kind]
end

local function abbreviate(value)
	return _G.AbbreviateNumbers(value)
end

---把一個（可能受限制的）數值變成顯示字串。
---
---Note: 回傳值在輸入受限制時同樣受限制，只能交給畫面元件顯示。
---@param value number
---@param format integer 上面三個常數之一；其他值當成跟著遊戲語言
---@param perSecond? boolean 這個值是每秒值
---@return string
function NumberFormat.format(value, format, perSecond)
	if format == NumberFormat.THOUSANDS then
		local options = thousandsOptions(perSecond and "perSecond" or "total")
		if options then
			-- pcall：遊戲函式不接受這組設定時，退回跟著遊戲語言縮寫。
			local ok, text = pcall(_G.AbbreviateNumbers, value, options)
			if ok then
				return text
			end
		end
	elseif format == NumberFormat.FULL then
		local whole = value
		if private.Readability.isReadable(value) then
			whole = math.floor(value)
		end
		-- pcall：這個函式若不接受受限制的值，退回跟著遊戲語言縮寫。
		local ok, text = pcall(_G.BreakUpLargeNumbers, whole)
		if ok then
			return text
		end
	end
	return abbreviate(value)
end
