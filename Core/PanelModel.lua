-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 右鍵面板的內容：換統計類型、換場次、清除資料。

---@type string, RigelNamespace
local _, private = ...
local localize = private.Locale.text

---@class RigelPanelItem
---@field text string
---@field checked boolean 現在選的就是這一項
---@field icon? string 遊戲內建圖示的完整路徑；場次沒有
---@field damageType? integer 選這一項要換成的統計類型
---@field selection? RigelSelection 選這一項要換成的場次

---@class RigelPanelContent
---@field types RigelPanelItem[]
---@field sessions RigelPanelItem[]
---@field clearText string

---@class RigelPanelModel
local PanelModel = {}
private.PanelModel = PanelModel

-- 常用的類型排前面，其餘接在後面。
---@type integer[]
PanelModel.TYPE_ORDER = { 0, 2, 5, 6, 7, 10, 1, 3, 4, 8, 9 }

---場次先列目前這場與整場，再來是 `available` 的各場。
---@param currentType integer
---@param currentSelection RigelSelection
---@param available RigelAvailableSession[]
---@return RigelPanelContent
function PanelModel.build(currentType, currentSelection, available)
	local types = {}
	for index, value in ipairs(PanelModel.TYPE_ORDER) do
		local damageType = private.DamageTypes.find(value)
		types[index] = {
			text = private.DamageTypes.nameOf(damageType),
			icon = damageType.icon,
			damageType = value,
			checked = value == currentType,
		}
	end
	local sessions = {}
	local function addSession(text, selection)
		local checked = private.Sessions.isSame(currentSelection, selection)
		sessions[#sessions + 1] = { text = text, selection = selection, checked = checked }
	end
	addSession(_G.DAMAGE_METER_CURRENT_SESSION or localize("sessionCurrent"), private.Sessions.CURRENT)
	addSession(_G.DAMAGE_METER_OVERALL_SESSION or localize("sessionOverall"), private.Sessions.OVERALL)
	for _, session in ipairs(available) do
		addSession(private.Sessions.label(session), { sessionID = session.sessionID })
	end
	return { types = types, sessions = sessions, clearText = localize("panelClearAll") }
end
