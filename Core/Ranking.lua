-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 挑出要顯示的列：前幾名，自己不在其中時最後一列換成自己。順序照遊戲回傳的順序。

---@type string, RigelNamespace
local _, private = ...

---@class RigelRankedSource
---@field rank integer 在回傳清單中的位置
---@field source table `combatSources` 的元素

---@class RigelRanking
local Ranking = {}
private.Ranking = Ranking

---Note: 只讀 `isLocalPlayer`（遊戲保證不受限制），其餘欄位不碰。
---@param sources table[]
---@param rowCount integer
---@param keepLocalPlayer boolean
---@return RigelRankedSource[]
function Ranking.select(sources, rowCount, keepLocalPlayer)
	local selected = {}
	local hasLocalPlayer = false
	for rank = 1, math.min(rowCount, #sources) do
		local source = sources[rank]
		selected[rank] = { rank = rank, source = source }
		if source.isLocalPlayer then
			hasLocalPlayer = true
		end
	end
	if not keepLocalPlayer or hasLocalPlayer or rowCount < 1 then
		return selected
	end
	for rank = rowCount + 1, #sources do
		if sources[rank].isLocalPlayer then
			selected[rowCount] = { rank = rank, source = sources[rank] }
			break
		end
	end
	return selected
end
