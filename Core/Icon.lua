-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 列左側的圖示要用什麼：職業圖示墊在下面，專精圖示能用時疊在上面。

---@type string, RigelNamespace
local _, private = ...

---@class RigelIcon
local Icon = {}
private.Icon = Icon

---職業圖示的內建材質名；非玩家單位沒有職業，回傳 nil。
---@param classFilename string 職業代碼；遊戲保證不受限制
---@return string|nil
function Icon.classAtlas(classFilename)
	if type(classFilename) ~= "string" or classFilename == "" then
		return nil
	end
	return "classicon-" .. string.lower(classFilename)
end

---專精圖示能不能交給貼圖元件。
---
---Note: 受限制的值看不出是不是 0，一律當作能用；是 0 時畫不出東西，看到的是下面的職業圖示。
---@param specIconID number|nil 可能受限制
---@return boolean usable
function Icon.hasSpecializationTexture(specIconID)
	if not private.Readability.isReadable(specIconID) then
		return true
	end
	return type(specIconID) == "number" and specIconID > 0
end
