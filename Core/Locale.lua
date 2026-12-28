-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 取字入口：依遊戲語言取畫面上的字。那個語言沒有就退回基準表，基準表也沒有就回傳鍵名。

---@type string, RigelNamespace
local _, private = ...

---@class RigelLocale
local Locale = {}
private.Locale = Locale

-- 基準表的語言代碼。
Locale.BASE = "zhTW"

---@type table<string, table<string, string>>
local tables = {}

---登記一個語言的字串表；同一個語言再登記一次會整張換掉。
---@param code string `GetLocale()` 的值
---@param strings table<string, string>
function Locale.register(code, strings)
	tables[code] = strings
end

---Note: 呼叫當下才讀遊戲語言；要用的字串表必須已經登記。
---@param key string
---@return string
function Locale.text(key)
	local getLocale = _G.GetLocale
	local current = getLocale and tables[getLocale()]
	local base = tables[Locale.BASE]
	return current and current[key] or base and base[key] or key
end
