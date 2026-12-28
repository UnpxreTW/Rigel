-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 把一場的資料整理成列的內容：名次、條長、各欄的字與名字。
--
-- Important: 受限制的值只會原樣留在列的資料裡，不判斷也不運算；要運算的先確認讀得到。

---@type string, RigelNamespace
local _, private = ...

---@class RigelRow
---@field rank integer
---@field source table `C_DamageMeter` 回傳的那一筆
---@field barMaximum number 可能受限制
---@field barValue number 可能受限制
---@field amount? number 主要數字；可能受限制；死亡紀錄沒有
---@field secondary? number 每秒值；可能受限制。主要數字就是每秒值、每秒值沒有意義，或是死亡紀錄時沒有
---@field percentage? number 占整場總量的百分比；值讀不到、總量為 0，或是死亡紀錄時沒有
---@field amountIsPerSecond? boolean 主要數字是每秒值
---@field suppressIcon? boolean 不畫圖示
---@field deathSeconds? number 死亡時間；只有死亡紀錄有，讀不到或是負數時沒有

---@class RigelPresentation
local Presentation = {}
private.Presentation = Presentation

---@param session table|nil `C_DamageMeter` 的場次資料
---@param damageType RigelDamageType
---@param rowCount integer
---@param keepSelf? boolean 自己不在前幾名時要不要換到最後一列；沒給就是要。只對會保留自己的統計類型有作用
---@return RigelRow[] rows
---@return boolean restricted 總量、每秒值或死亡時間還讀不到，之後要再整理一次
function Presentation.build(session, damageType, rowCount, keepSelf)
	local rows = {}
	if type(session) ~= "table" or type(session.combatSources) ~= "table" then
		return rows, false
	end
	local restricted = false
	local isReadable = private.Readability.isReadable
	local keepLocalPlayer = keepSelf ~= false and damageType.keepsLocalPlayer == true
	local ranked = private.Ranking.select(session.combatSources, rowCount, keepLocalPlayer)
	for index, entry in ipairs(ranked) do
		local source = entry.source
		local row = { rank = entry.rank, source = source, suppressIcon = damageType.suppressIcon }
		if damageType.isDeaths then
			row.barMaximum = 1
			row.barValue = 1
			local seconds = source.deathTimeSeconds
			if not isReadable(seconds) then
				restricted = true
			elseif type(seconds) == "number" and seconds >= 0 then
				row.deathSeconds = seconds
			end
		else
			row.barMaximum = session.maxAmount
			row.barValue = source.totalAmount
			if damageType.perSecond then
				row.amount = source.amountPerSecond
				row.amountIsPerSecond = true
			else
				row.amount = source.totalAmount
				if not damageType.noSecondary then
					row.secondary = source.amountPerSecond
				end
			end
			if not isReadable(session.totalAmount, source.totalAmount, source.amountPerSecond) then
				restricted = true
			elseif session.totalAmount > 0 then
				row.percentage = source.totalAmount / session.totalAmount * 100
			end
		end
		rows[index] = row
	end
	return rows, restricted
end

---玩家名字只留角色名：拿掉最後一段「-伺服器名」；永恆版另外拿掉空格後面的姓氏。
---名字受限制，或不是玩家（寵物、敵方生物）時，原樣回傳。
---@param name string 可能受限制
---@param isPlayer boolean
---@return string name 輸入受限制時同樣受限制
function Presentation.characterName(name, isPlayer)
	if not isPlayer or not private.Readability.isReadable(name) or type(name) ~= "string" then
		return name
	end
	local short = string.match(name, "^(.+)%-[^%-]*$") or name
	if private.Client.isForever() then
		-- 角色名與姓氏之間是空格；角色名本身沒有空格。
		short = string.match(short, "^([^ ]+) ") or short
	end
	return short
end

---是不是玩家，看識別碼的開頭；識別碼讀不到時當作不是。
---@param sourceGUID string|nil 可能受限制
---@return boolean
function Presentation.isPlayerGUID(sourceGUID)
	if not private.Readability.isReadable(sourceGUID) or type(sourceGUID) ~= "string" then
		return false
	end
	return string.sub(sourceGUID, 1, 7) == "Player-"
end

---@param source table `C_DamageMeter` 回傳的那一筆
---@return string name 名字受限制時是原值
function Presentation.sourceName(source)
	return Presentation.characterName(source.name, Presentation.isPlayerGUID(source.sourceGUID))
end

---分與秒，例：75 秒寫成 1:15。
---@param seconds number
---@return string
function Presentation.clockText(seconds)
	local whole = math.floor(seconds)
	return string.format("%d:%02d", math.floor(whole / 60), whole % 60)
end

---列右側各欄的字，由左到右是主要數字、每秒值、百分比；沒有的不佔一欄。死亡紀錄只有死亡時間。
---@param row RigelRow
---@param numberFormat integer `NumberFormat` 的常數
---@param showSecondary boolean 要不要列出每秒值；寬度夠不夠由呼叫端判斷
---@return string[] columns 值受限制時，對應的字串同樣受限制
function Presentation.columns(row, numberFormat, showSecondary)
	if row.deathSeconds then
		return { Presentation.clockText(row.deathSeconds) }
	end
	-- 主要數字與每秒值可能受限制，不能判真假，看型別才知道有沒有。
	if type(row.amount) == "nil" then
		return {}
	end
	local format = private.NumberFormat.format
	local columns = { format(row.amount, numberFormat, row.amountIsPerSecond) }
	if showSecondary and type(row.secondary) ~= "nil" then
		columns[#columns + 1] = format(row.secondary, numberFormat, true)
	end
	if row.percentage then
		columns[#columns + 1] = string.format("%.0f%%", row.percentage)
	end
	return columns
end
