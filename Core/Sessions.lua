-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 每個列表目前看哪一場，以及向遊戲讀那一場的資料。
-- 選擇只放在記憶體：場次編號不保證下次登入還有效。

---@type string, RigelNamespace
local _, private = ...
local localize = private.Locale.text

-- `Enum.DamageMeterSessionType` 的值。
local OVERALL = 0
local CURRENT = 1
-- 選定的場次連續這麼多次不在清單裡，才回到目前這場。
local MISSES_BEFORE_DROP = 3

---一次只選一場。
---
---Important: 兩個欄位只會有一個。
---@class RigelSelection
---@field sessionType? integer 目前這場或整場
---@field sessionID? integer 指定的那一場

-- 遊戲的介面文件沒有把這份清單標成受限制，所以欄位直接比較。
---@class RigelAvailableSession 遊戲列出的一場
---@field sessionID integer
---@field name string 可能是空字串
---@field durationSeconds? number

---@class RigelSessions
local Sessions = {}
private.Sessions = Sessions

---@type RigelSelection
Sessions.OVERALL = { sessionType = OVERALL }
---@type RigelSelection
Sessions.CURRENT = { sessionType = CURRENT }

---@type table<string, RigelSelection>
local selections = {}
---@type table<string, integer> 選定的場次連續幾次不在清單裡
local misses = {}

---沒選過就是目前這場。
---@param listKey string
---@return RigelSelection
function Sessions.get(listKey)
	return selections[listKey] or Sessions.CURRENT
end

---@param listKey string
---@param selection RigelSelection
function Sessions.set(listKey, selection)
	selections[listKey] = selection
	misses[listKey] = nil
end

---所有列表回到「目前這場」。
function Sessions.reset()
	selections = {}
end

---兩個選擇是不是同一場。
---@param first RigelSelection
---@param second RigelSelection
---@return boolean
function Sessions.isSame(first, second)
	return first.sessionType == second.sessionType and first.sessionID == second.sessionID
end

---客戶端沒有傷害統計時是 `nil`。
---
---Important: 對 `nil` 取函式的錯發生在進 `pcall` 之前，攔不到，呼叫端要先擋掉。
---@return table|nil
local function meter()
	return _G.C_DamageMeter
end

---讀一個列表目前場次的資料。
---@param listKey string
---@param damageTypeValue integer
---@return table|nil session 讀不到時是 nil
function Sessions.fetch(listKey, damageTypeValue)
	local selection = Sessions.get(listKey)
	local damageMeter = meter()
	if not damageMeter then
		return nil
	end
	local ok, session
	-- pcall：場次可能已被清掉，遊戲函式會拋錯。
	if selection.sessionID then
		ok, session = pcall(damageMeter.GetCombatSessionFromID, selection.sessionID, damageTypeValue)
	else
		ok, session = pcall(damageMeter.GetCombatSessionFromType, selection.sessionType, damageTypeValue)
	end
	if ok then
		return session
	end
	return nil
end

---讀某個人（或生物）在列表目前場次的明細。
---
---Important: 參數不能是受限制的值，呼叫端先檢查。
---@param listKey string
---@param damageTypeValue integer
---@param sourceGUID string|nil
---@param sourceCreatureID integer|nil
---@return table|nil data 讀不到時是 nil
function Sessions.fetchSource(listKey, damageTypeValue, sourceGUID, sourceCreatureID)
	local selection = Sessions.get(listKey)
	local damageMeter = meter()
	if not damageMeter then
		return nil
	end
	local ok, data
	-- pcall：場次可能已被清掉，遊戲函式會拋錯。
	if selection.sessionID then
		local read = damageMeter.GetCombatSessionSourceFromID
		ok, data = pcall(read, selection.sessionID, damageTypeValue, sourceGUID, sourceCreatureID)
	else
		local read = damageMeter.GetCombatSessionSourceFromType
		ok, data = pcall(read, selection.sessionType, damageTypeValue, sourceGUID, sourceCreatureID)
	end
	if ok then
		return data
	end
	return nil
end

---場次的名稱，寫法同內建視窗：沒有名稱時寫編號，有長度時附在後面。
---@param available RigelAvailableSession
---@return string
function Sessions.label(available)
	local name = available.name
	if not name or name == "" then
		local numberFormat = _G.DAMAGE_METER_COMBAT_NUMBER or localize("sessionNumbered")
		name = string.format(numberFormat, available.sessionID)
	end
	if available.durationSeconds and _G.SecondsToClock then
		name = string.format("%s [%s]", name, _G.SecondsToClock(available.durationSeconds))
	end
	return name
end

---遊戲列得出來的場次；讀不到時是空的。
---@return RigelAvailableSession[]
function Sessions.available()
	local damageMeter = meter()
	if not damageMeter then
		return {}
	end
	-- pcall：遊戲拒絕列出時當作沒有。
	local ok, sessions = pcall(damageMeter.GetAvailableCombatSessions)
	if ok and type(sessions) == "table" then
		return sessions
	end
	return {}
end

---選定的場次連續 `MISSES_BEFORE_DROP` 次不在清單裡，才回到目前這場；清單可能只是暫時空著。
---清單讀不到的那一次不計。
---@param listKey string
---@return boolean pending 這次找不到但還沒放棄，要再確認一次
function Sessions.dropMissing(listKey)
	local selected = Sessions.get(listKey).sessionID
	if not selected then
		return false
	end
	-- pcall：清單讀不到時保留原本的選擇。
	local ok, sessions = pcall(function()
		return _G.C_DamageMeter.GetAvailableCombatSessions()
	end)
	if not ok or type(sessions) ~= "table" then
		return false
	end
	for _, available in ipairs(sessions) do
		if available.sessionID == selected then
			misses[listKey] = nil
			return false
		end
	end
	misses[listKey] = (misses[listKey] or 0) + 1
	if misses[listKey] < MISSES_BEFORE_DROP then
		return true
	end
	Sessions.set(listKey, Sessions.CURRENT)
	return false
end

---列表標頭要附的場次名稱；目前這場不附，選定的那一場不在清單裡時也不附。
---@param listKey string
---@return string|nil
function Sessions.titleSuffix(listKey)
	local selection = Sessions.get(listKey)
	if selection.sessionID then
		for _, available in ipairs(Sessions.available()) do
			if available.sessionID == selection.sessionID then
				return Sessions.label(available)
			end
		end
		return nil
	end
	if selection.sessionType == OVERALL then
		return _G.DAMAGE_METER_OVERALL_SESSION or localize("sessionOverall")
	end
	return nil
end
