-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 列表標頭：沿用內建任務追蹤的分段標頭樣板，但不向任務追蹤列表登記；樣板不存在就自己畫同樣的版面。
--
-- Important: 收合鈕會呼叫父框的 `ToggleCollapsed`，父框必須提供。

---@type string, RigelNamespace
local _, private = ...

---@class RigelHeader
local Header = {}
private.Header = Header

---@class RigelHeaderFrame
---@field Text table 標題文字
---@field MinimizeButton table 收合鈕
---@field SetCollapsed fun(self: RigelHeaderFrame, collapsed: boolean) 換收合鈕的圖

-- 標題的寬，與內建樣板相同；不設寬度的話，標題太長會蓋過收合鈕。
local TITLE_WIDTH = 200

-- 依收合狀態換收合鈕的圖，只給自己畫的標頭用；圖與內建樣板相同。
local function setButtonAtlas(header, collapsed)
	local state = collapsed and "expand" or "collapse"
	header.MinimizeButton:GetNormalTexture():SetAtlas("ui-questtrackerbutton-secondary-" .. state, true)
	header.MinimizeButton:GetPushedTexture():SetAtlas("ui-questtrackerbutton-secondary-" .. state .. "-pressed", true)
end

-- 標題沿用內建任務追蹤分段標題的字型物件（字型、字級、顏色、陰影都在裡面）。
-- 編輯模式改任務追蹤的文字大小時，遊戲改的是這個物件本身，沿用它的字跟著變。
-- 客戶端沒有這個物件時，退回 13 級字與金色。
local function applyTitleStyle(text)
	if _G.ObjectiveTrackerHeaderFont then
		text:SetFontObject(_G.ObjectiveTrackerHeaderFont)
		return
	end
	if _G.Game13FontShadow then
		text:SetFontObject(_G.Game13FontShadow)
	end
	local gold = _G.NORMAL_FONT_COLOR
	if gold then
		text:SetTextColor(gold.r, gold.g, gold.b)
	else
		text:SetTextColor(1, 0.82, 0)
	end
end

local function createPlain(parent)
	local header = CreateFrame("Frame", nil, parent)
	header:SetSize(private.Layout.FALLBACK_WIDTH, private.Layout.HEADER_HEIGHT)
	local background = header:CreateTexture(nil, "BACKGROUND")
	background:SetAtlas("UI-QuestTracker-Secondary-Objective-Header", true)
	background:SetPoint("CENTER")
	header.Text = header:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	header.Text:SetPoint("LEFT", 7, 0)
	header.Text:SetWidth(TITLE_WIDTH)
	header.Text:SetWordWrap(false)
	local button = CreateFrame("Button", nil, header)
	button:SetSize(16, 16)
	button:SetPoint("RIGHT", 1, 0)
	-- 先給圖，按鈕才有貼圖可以換；真正的圖由 `SetCollapsed` 決定。
	button:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
	button:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
	button:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
	button:SetScript("OnClick", function()
		parent:ToggleCollapsed()
	end)
	header.MinimizeButton = button
	header.SetCollapsed = setButtonAtlas
	return header
end

---設定旁白念出的收合鈕名稱；客戶端沒有旁白功能時不做事。不加滑鼠提示。
---@param header RigelHeaderFrame
---@param name string
function Header.setNarrationName(header, name)
	local utility = _G.NarrationUtil
	if utility and utility.SetStaticName then
		utility.SetStaticName(header.MinimizeButton, name)
	end
end

---@param parent table 提供 `ToggleCollapsed` 的框
---@return RigelHeaderFrame
function Header.create(parent)
	-- pcall：樣板不存在時 `CreateFrame` 會拋錯，改用自己畫的標頭。
	local ok, header = pcall(CreateFrame, "Frame", nil, parent, "ObjectiveTrackerModuleHeaderTemplate")
	if not ok then
		header = createPlain(parent)
	end
	header:SetPoint("TOPLEFT")
	applyTitleStyle(header.Text)
	-- 換字型物件可能連對齊方式一起換掉，所以最後才設對齊。
	header.Text:SetJustifyH("LEFT")
	return header
end
