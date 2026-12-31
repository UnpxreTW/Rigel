-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 一個人（或生物）的技能組成：每個技能的數字、占比，以及是誰打的或對誰打的。順序照遊戲回傳的順序。
--
-- Important: 列出的技能，數字、名字與職業全部讀得到才整理；有一個受限制就整份不給，不會只列一部分。
-- 不顯示的數字也算，例如斷法的每秒值；對方是不是生物或寵物讀不到時例外，只是名字不動。

---@type string, RigelNamespace
local _, private = ...

---@class RigelSpellLine
---@field spellID integer
---@field creatureName? string 寵物等召喚物的名字；自己打的沒有
---@field unitName? string 對方單位（例如承受傷害時的攻擊者）的名字；遊戲沒給就沒有
---@field unitClassFilename? string 對方單位的職業代碼；有對方單位才有，照遊戲給的值
---@field amount number
---@field perSecond? number 統計類型的每秒值沒有意義時沒有
---@field percentage? number 占這個人自己總量的百分比；總量為 0 時沒有

---@class RigelBreakdown
local Breakdown = {}
private.Breakdown = Breakdown

-- 最多列出幾個技能，其餘不列。
Breakdown.MAXIMUM_LINES = 19

-- 沒有名字時，遊戲給的可能是空字串，一律當成沒有。
local function nonEmpty(text)
	if text == "" then
		return nil
	end
	return text
end

---@param spell table 遊戲回傳的一個技能
---@param total number 這個人自己的總量
---@param damageType RigelDamageType
---@return RigelSpellLine|nil line 數字、名字或職業受限制時回傳 nil
local function lineOf(spell, total, damageType)
	local isReadable = private.Readability.isReadable
	local details = spell.combatSpellDetails
	if not isReadable(spell.spellID, spell.totalAmount, spell.amountPerSecond, spell.creatureName, details) then
		return nil
	end
	if type(details) ~= "table" then
		details = {}
	end
	if not isReadable(details.unitName, details.unitClassFilename) then
		return nil
	end
	local line = {
		spellID = spell.spellID,
		creatureName = nonEmpty(spell.creatureName),
		amount = spell.totalAmount,
	}
	local unitName = nonEmpty(details.unitName)
	if unitName then
		-- 兩個旗標都讀得到、而且都不是，才當成玩家；其餘保留原本的名字。
		local isPlayer = isReadable(details.isMob, details.isPet) and details.isMob == false and details.isPet == false
		line.unitName = private.Presentation.characterName(unitName, isPlayer)
		line.unitClassFilename = details.unitClassFilename
	end
	if not damageType.noSecondary then
		line.perSecond = spell.amountPerSecond
	end
	if total > 0 then
		line.percentage = spell.totalAmount / total * 100
	end
	return line
end

---@param data table|nil `C_DamageMeter` 單一來源的資料
---@param damageType RigelDamageType
---@return RigelSpellLine[]|nil lines 沒有資料、總量或技能，或是數字、名字、職業有一個受限制時回傳 nil
function Breakdown.lines(data, damageType)
	if type(data) ~= "table" or type(data.combatSpells) ~= "table" then
		return nil
	end
	local total = data.totalAmount
	if not private.Readability.isReadable(total) or type(total) ~= "number" then
		return nil
	end
	local lines = {}
	for index = 1, math.min(#data.combatSpells, Breakdown.MAXIMUM_LINES) do
		local line = lineOf(data.combatSpells[index], total, damageType)
		if not line then
			return nil
		end
		lines[index] = line
	end
	if #lines == 0 then
		return nil
	end
	return lines
end
