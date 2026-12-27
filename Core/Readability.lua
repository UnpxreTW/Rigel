-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 「數值現在能不能讀」的判斷。
--
-- Important: 受限制（secret）的值只能原樣交給畫面元件顯示，不能比較、運算、判真假、當索引。
-- 任何要運算的地方先經這裡，以值本身為準、不看戰鬥或限制旗標。

---@type string, RigelNamespace
local _, private = ...

---@class RigelReadability
local Readability = {}
private.Readability = Readability

---這些值是否都能拿來運算。客戶端沒有 `issecretvalue` 時視為可讀。
---@param ... any
---@return boolean
function Readability.isReadable(...)
	local isSecret = _G.issecretvalue
	if type(isSecret) ~= "function" then
		return true
	end
	for index = 1, select("#", ...) do
		if isSecret((select(index, ...))) then
			return false
		end
	end
	return true
end
