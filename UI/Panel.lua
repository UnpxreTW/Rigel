-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 右鍵面板：上面兩欄是統計類型，下面是場次與清除。底色與線條都是純色，不用遊戲的選單元件。
-- 選了就關、右鍵關、點別處關；不會因為滑鼠移過去就打開。
--
-- Important: 不接 Esc。Esc 的處理清單由內建介面共用，插件寫進去有影響內建流程的風險，所以不登記。

---@type string, RigelNamespace
local _, private = ...

---@class RigelPanel
local Panel = {}
private.Panel = Panel

---@class RigelPanelOwner
---@field frame table 列表的框；面板貼在它旁邊，縮放要和 `UIParent` 相同

---@class RigelPanelReset
---@field reset true 選的是清除

local PADDING = 8
local TITLE_HEIGHT = 20
local ITEM_HEIGHT = 20
-- 分隔線那一段的高，線畫在正中間。
local SEPARATOR_HEIGHT = 9
-- 一次最多列幾場，其餘用滾輪捲動。
local VISIBLE_SESSIONS = 8
-- 面板與列表之間的距離。
local GAP = 6
local FONT = "GameFontHighlightSmall"
local TITLE_FONT = "GameFontNormal"

local frame = nil
---@type RigelPanelOwner|nil
local owner = nil
-- 滑鼠在 owner 的列表上按下右鍵時，面板當場關掉並記下是誰的；放開時會再呼叫一次 `toggle`，那一次不要打開。
local closedByPress = nil
---@type RigelPanelContent|nil
local content = nil
local onChoose = nil
local scrollOffset = 0
local typeButtons = {}
local sessionButtons = {}
local clearButton = nil
local title = nil
local separators = {}
-- 量字寬用的隱藏文字，字型分別與項目、標題相同。
-- 不定位：遊戲在定位鏈受限制時，量到的寬也受限制，不能直接量畫在面板上的字。
local itemMeasure = nil
local titleMeasure = nil
local width = 0

local function textWidth(measure, text)
	measure:SetText(text)
	return measure:GetUnboundedStringWidth()
end

-- 依最寬的類型名稱與單欄各列的字決定面板寬。場次全部都量，捲動時寬度才不會變。
local function fitWidth(heading)
	local widestType = 0
	local widestRow = math.max(textWidth(titleMeasure, heading), textWidth(itemMeasure, content.clearText))
	for _, item in ipairs(content.types) do
		widestType = math.max(widestType, textWidth(itemMeasure, item.text))
	end
	for _, item in ipairs(content.sessions) do
		widestRow = math.max(widestRow, textWidth(itemMeasure, item.text))
	end
	return private.Layout.panelWidth(widestType, widestRow)
end

---關掉面板；還沒建立時不做事。
function Panel.hide()
	if frame then
		frame:Hide()
	end
	owner = nil
end

---@return boolean
function Panel.isShown()
	return frame ~= nil and owner ~= nil and frame:IsShown()
end

local function choose(item)
	local handler = onChoose
	Panel.hide()
	handler(item)
end

local function createButton(onClick)
	local button = CreateFrame("Button", nil, frame)
	button:SetHeight(ITEM_HEIGHT)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button.background = button:CreateTexture(nil, "BACKGROUND")
	button.background:SetAllPoints()
	button.background:SetColorTexture(1, 0.82, 0, 0.18)
	local highlight = button:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints()
	highlight:SetColorTexture(1, 1, 1, 0.1)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetSize(16, 16)
	button.icon:SetPoint("LEFT", button, "LEFT", 2, 0)
	button.text = button:CreateFontString(nil, "OVERLAY", FONT)
	button.text:SetJustifyH("LEFT")
	button.text:SetWordWrap(false)
	button:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "RightButton" then
			Panel.hide()
		else
			onClick()
		end
	end)
	return button
end

-- 類型與場次的按鈕：點擊時選的是當時畫在上面的那一項。
local function itemButton(buttons, index)
	local button = buttons[index]
	if not button then
		button = createButton(function()
			choose(button.item)
		end)
		buttons[index] = button
	end
	return button
end

local function paint(button, item)
	button.item = item
	button.text:ClearAllPoints()
	button.text:SetPoint("RIGHT", button, "RIGHT", -2, 0)
	button.text:SetPoint("LEFT", button, "LEFT", item.icon and 22 or 6, 0)
	button.text:SetText(item.text)
	if item.checked then
		button.text:SetTextColor(1, 0.82, 0)
		button.background:Show()
	else
		button.text:SetTextColor(1, 1, 1)
		button.background:Hide()
	end
	if item.icon then
		button.icon:SetTexture(item.icon)
		button.icon:Show()
	else
		button.icon:Hide()
	end
	button:Show()
end

local function place(button, x, y, buttonWidth)
	button:ClearAllPoints()
	button:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
	button:SetWidth(buttonWidth)
end

local function placeSeparator(index, y)
	local line = separators[index]
	if not line then
		line = frame:CreateTexture(nil, "ARTWORK")
		line:SetColorTexture(1, 1, 1, 0.15)
		line:SetHeight(1)
		separators[index] = line
	end
	local middle = y + (SEPARATOR_HEIGHT - 1) / 2
	line:ClearAllPoints()
	line:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, -middle)
	line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PADDING, -middle)
end

-- 依目前的內容與捲動位置排版；y 是離面板上緣的距離。
local function layout()
	local inner = width - 2 * PADDING
	local y = PADDING + TITLE_HEIGHT
	for index, item in ipairs(content.types) do
		local button = itemButton(typeButtons, index)
		local column = (index - 1) % 2
		local top = y + math.floor((index - 1) / 2) * ITEM_HEIGHT
		place(button, PADDING + column * inner / 2, top, inner / 2)
		paint(button, item)
	end
	y = y + math.ceil(#content.types / 2) * ITEM_HEIGHT
	placeSeparator(1, y)
	y = y + SEPARATOR_HEIGHT
	local visible = math.min(#content.sessions, VISIBLE_SESSIONS)
	for row = 1, VISIBLE_SESSIONS do
		local button = itemButton(sessionButtons, row)
		if row <= visible then
			place(button, PADDING, y + (row - 1) * ITEM_HEIGHT, inner)
			paint(button, content.sessions[row + scrollOffset])
		else
			button:Hide()
		end
	end
	y = y + visible * ITEM_HEIGHT
	placeSeparator(2, y)
	y = y + SEPARATOR_HEIGHT
	place(clearButton, PADDING, y, inner)
	paint(clearButton, { text = content.clearText, checked = false })
	frame:SetSize(width, y + ITEM_HEIGHT + PADDING)
end

local function scroll(_, delta)
	local maximum = math.max(0, #content.sessions - VISIBLE_SESSIONS)
	scrollOffset = math.max(0, math.min(maximum, scrollOffset - delta))
	layout()
end

local function onGlobalMouseDown(_, _, button)
	closedByPress = nil
	if not Panel.isShown() then
		return
	end
	-- 定位鏈受限制時，滑鼠在不在上面也讀不到。讀不到滑鼠在不在面板上時就不關，才選得了項目，也還能用右鍵關。
	local isReadable = private.Readability.isReadable
	local isOverPanel = frame:IsMouseOver()
	if not isReadable(isOverPanel) or isOverPanel then
		return
	end
	if button == "RightButton" then
		local isOverOwner = owner.frame:IsMouseOver()
		if isReadable(isOverOwner) and isOverOwner then
			closedByPress = owner
		end
	end
	Panel.hide()
end

---建立面板；登入後呼叫一次。
function Panel.create()
	frame = CreateFrame("Frame", nil, UIParent)
	frame:SetFrameStrata("DIALOG")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	frame:Hide()
	local background = frame:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetColorTexture(0.05, 0.05, 0.06, 0.94)
	title = frame:CreateFontString(nil, "OVERLAY", TITLE_FONT)
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, -PADDING)
	title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PADDING, -PADDING)
	title:SetJustifyH("LEFT")
	title:SetWordWrap(false)
	itemMeasure = frame:CreateFontString(nil, "OVERLAY", FONT)
	itemMeasure:Hide()
	titleMeasure = frame:CreateFontString(nil, "OVERLAY", TITLE_FONT)
	titleMeasure:Hide()
	clearButton = createButton(function()
		choose({ reset = true })
	end)
	frame:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" then
			Panel.hide()
		end
	end)
	frame:SetScript("OnMouseWheel", scroll)
	frame:SetScript("OnEvent", onGlobalMouseDown)
	frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
end

-- 面板放在列表左邊；左邊放不下才放右邊。
local function anchor(list)
	local left = list.frame:GetLeft()
	local fitsLeft = true
	if private.Readability.isReadable(left) and type(left) == "number" then
		fitsLeft = left >= width + GAP
	end
	frame:ClearAllPoints()
	if fitsLeft then
		frame:SetPoint("TOPRIGHT", list.frame, "TOPLEFT", -GAP, 0)
	else
		frame:SetPoint("TOPLEFT", list.frame, "TOPRIGHT", GAP, 0)
	end
end

---開或關某個列表的面板；已經開著別的列表的，就換成這一個。
---@param list RigelPanelOwner
---@param heading string 標明是哪一個列表
---@param model RigelPanelContent
---@param handler fun(item: RigelPanelItem|RigelPanelReset) 選了一項時呼叫，這時面板已經關掉
function Panel.toggle(list, heading, model, handler)
	if closedByPress == list then
		closedByPress = nil
		return
	end
	if Panel.isShown() and owner == list then
		Panel.hide()
		return
	end
	owner, content, onChoose, scrollOffset = list, model, handler, 0
	title:SetText(heading)
	width = fitWidth(heading)
	layout()
	anchor(list)
	frame:Show()
end
