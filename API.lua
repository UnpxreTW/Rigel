-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 對外的全域表 Rigel：只放 API 與版本常數，內部模組掛在命名空間上、不公開。
--
-- Important: 本檔在 toc 中排最後。

---@type string, RigelNamespace
local _, private = ...

---@class Rigel
---@field VERSION string 版本常數
---@field API RigelAPI
Rigel = {}
Rigel.VERSION = private.VERSION

---@class RigelAPI
Rigel.API = {}

---每個列表目前顯示幾名；存檔尚未載入時為 nil。
---@return integer|nil
function Rigel.API.GetRowCount()
	return private.database and private.database.rowCount
end
