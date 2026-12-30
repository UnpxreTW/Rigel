-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 測試用的假遊戲環境：受限制值、介面版號、遊戲語言與遊戲的數字函式。
-- 傷害統計由各規格自己放進 `C_DamageMeter`，跑完會還原。

---@class RigelTestEnvironment
---@field saved table<string, { value: any }> 裝上前的全域
---@field interfaceVersion integer `GetBuildInfo()` 回傳的介面版號
---@field locale string `GetLocale()` 回傳的語言代碼
---@field configurations table[] 傳給 `CreateAbbreviateConfig` 的斷點，依呼叫順序
local Environment = {}
Environment.__index = Environment

local MANAGED_GLOBALS = {
	"AbbreviateNumbers",
	"BreakUpLargeNumbers",
	"C_DamageMeter",
	"CreateAbbreviateConfig",
	"DAMAGE_METER_COMBAT_NUMBER",
	"DAMAGE_METER_CURRENT_SESSION",
	"DAMAGE_METER_OVERALL_SESSION",
	"GetBuildInfo",
	"GetLocale",
	"SecondsToClock",
	"issecretvalue",
}

local secrets = setmetatable({}, { __mode = "k" })

local function forbidden()
	error("對受限制值做了運算")
end

---做出一個受限制值：運算、大小比較、兩個受限制值相比、串接、取長度、取欄位都拋錯。
---
---Note: 判真假、與其他型別或自己做 `==`、當 table 的鍵，在 Lua 5.1 都無法攔截。
---@param hidden any
---@return userdata
function Environment.secret(hidden)
	local value = newproxy(true)
	local metatable = getmetatable(value)
	for _, event in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__unm", "__eq", "__lt", "__le" }) do
		metatable[event] = forbidden
	end
	metatable.__concat = forbidden
	metatable.__len = forbidden
	metatable.__index = forbidden
	secrets[value] = { hidden = hidden }
	return value
end

---@param value any
---@return boolean
function Environment.isSecret(value)
	return secrets[value] ~= nil
end

-- 斷點的意思：取第一個不大於原值的斷點，小數位數由 fractionDivisor 決定。
--
-- Note: 小數補零是替身的假設，遊戲顯示的可能是 1K 而不是 1.0K。
local function abbreviateWith(breakpoints, value)
	for _, step in ipairs(breakpoints) do
		if value >= step.breakpoint then
			local digits = #tostring(step.fractionDivisor) - 1
			local shown = math.floor(value / step.significandDivisor) / step.fractionDivisor
			return string.format("%." .. digits .. "f", shown) .. step.abbreviation
		end
	end
	return tostring(value)
end

-- 遊戲的數字函式接受受限制值，回傳同樣受限制的字串。
local function describeNumber(mark, value)
	if Environment.isSecret(value) then
		return Environment.secret(mark .. tostring(secrets[value].hidden))
	end
	return mark .. tostring(value)
end

---取出受限制值裡的原值，只給規格比對用。
---@param value userdata
---@return any
function Environment.reveal(value)
	return secrets[value].hidden
end

---@return RigelTestEnvironment
function Environment.new()
	local environment = { saved = {}, interfaceVersion = 120107, locale = "zhTW", configurations = {} }
	return setmetatable(environment, Environment)
end

function Environment:install()
	for _, name in ipairs(MANAGED_GLOBALS) do
		self.saved[name] = { value = _G[name] }
		_G[name] = nil
	end
	_G.issecretvalue = Environment.isSecret
	_G.CreateAbbreviateConfig = function(breakpoints)
		self.configurations[#self.configurations + 1] = breakpoints
		return { breakpoints = breakpoints }
	end
	_G.AbbreviateNumbers = function(value, options)
		if not options then
			return describeNumber("預設:", value)
		end
		if Environment.isSecret(value) then
			return Environment.secret(abbreviateWith(options.config.breakpoints, secrets[value].hidden))
		end
		return abbreviateWith(options.config.breakpoints, value)
	end
	_G.BreakUpLargeNumbers = function(value)
		return describeNumber("完整:", value)
	end
	_G.GetBuildInfo = function()
		return "0.0.0", "0", "", self.interfaceVersion
	end
	_G.GetLocale = function()
		return self.locale
	end
end

function Environment:uninstall()
	for _, name in ipairs(MANAGED_GLOBALS) do
		_G[name] = self.saved[name].value
	end
end

return Environment
