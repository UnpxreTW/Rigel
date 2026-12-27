-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 現在是哪一個客戶端。判斷只放在這裡，依 `GetBuildInfo()` 回報的介面版號。

---@type string, RigelNamespace
local _, private = ...

---@class RigelClient
local Client = {}
private.Client = Client

-- 永恆版從 1.60 起，介面版號 16000 以上（目前是 16001）；正式版是六位數（目前是 120107）。
local FOREVER_FIRST = 16000
local FOREVER_END = 20000

---@return boolean
function Client.isForever()
	local interfaceVersion = select(4, _G.GetBuildInfo())
	if type(interfaceVersion) ~= "number" then
		return false
	end
	return interfaceVersion >= FOREVER_FIRST and interfaceVersion < FOREVER_END
end
