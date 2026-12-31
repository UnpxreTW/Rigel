-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

-- 假元件：只記下規格要看的狀態，其餘方法什麼都不做。
local methods = {}
local frames = {}

local function newWidget(kind, parent)
	return setmetatable({ kind = kind, parent = parent, scripts = {}, points = {}, shown = true }, {
		__index = function(_, name)
			return methods[name] or function() end
		end,
	})
end

function methods:SetScript(name, handler)
	self.scripts[name] = handler
end

function methods:RegisterEvent(event)
	self.event = event
end

function methods:RegisterForClicks(...)
	self.clicks = { ... }
end

function methods:Show()
	self.shown = true
end

function methods:Hide()
	self.shown = false
end

function methods:IsShown()
	return self.shown
end

function methods:IsMouseOver()
	return rawget(self, "mouseOver") == true
end

function methods:GetLeft()
	return rawget(self, "left")
end

function methods:SetPoint(...)
	self.points[#self.points + 1] = { ... }
end

function methods:ClearAllPoints()
	self.points = {}
end

function methods:SetWidth(width)
	self.width = width
end

function methods:SetSize(width, height)
	self.width, self.height = width, height
end

function methods:SetText(text)
	self.content = text
end

-- 假的字寬：一個位元組算 10。
function methods:GetUnboundedStringWidth()
	return 10 * #self.content
end

function methods:SetTextColor(red, green, blue)
	self.color = { red, green, blue }
end

function methods:SetTexture(texture)
	self.texture = texture
end

function methods:CreateTexture()
	return newWidget("Texture", self)
end

function methods:CreateFontString()
	return newWidget("FontString", self)
end

describe("Panel", function()
	local environment, Panel, panel, list, other, chosen

	before_each(function()
		environment = Environment.new()
		environment:install()
		frames = {}
		_G.CreateFrame = function(kind, _, parent)
			local created = newWidget(kind, parent)
			frames[#frames + 1] = created
			return created
		end
		local private = {}
		for _, path in ipairs({ "Core/Readability.lua", "Core/Layout.lua", "UI/Panel.lua" }) do
			assert(loadfile(path))("Rigel", private)
		end
		Panel = private.Panel
		list = { frame = newWidget("Frame") }
		other = { frame = newWidget("Frame") }
		chosen = {}
	end)

	after_each(function()
		environment:uninstall()
		_G.CreateFrame = nil
	end)

	local function create()
		Panel.create()
		panel = frames[1]
	end

	local function model(sessionCount)
		local sessions = {}
		for index = 1, sessionCount do
			sessions[index] = { text = "S" .. index, checked = index == 2 }
		end
		return {
			types = {
				{ text = "T1", checked = true, icon = "icon1" },
				{ text = "T2", checked = false, icon = "icon2" },
				{ text = "T3", checked = false, icon = "icon3" },
			},
			sessions = sessions,
			clearText = "clear",
		}
	end

	local function toggle(target, content)
		Panel.toggle(target, "heading", content or model(2), function(item)
			assert.is_false(Panel.isShown())
			chosen[#chosen + 1] = item
		end)
	end

	-- 看得到的按鈕，由上到下、由左到右；每個是 { 字, x, y, 寬 }。
	local function visibleButtons()
		local found = {}
		for _, button in ipairs(frames) do
			if button.kind == "Button" and button.shown then
				local point = button.points[1]
				found[#found + 1] = { button.text.content, point[4], -point[5], button.width, button = button }
			end
		end
		table.sort(found, function(left, right)
			if left[3] ~= right[3] then
				return left[3] < right[3]
			end
			return left[2] < right[2]
		end)
		return found
	end

	local function sessionTexts()
		local texts = {}
		for _, entry in ipairs(visibleButtons()) do
			if string.match(entry[1], "^S%d") then
				texts[#texts + 1] = entry[1]
			end
		end
		return texts
	end

	local function click(text, mouseButton)
		for _, entry in ipairs(visibleButtons()) do
			if entry[1] == text then
				assert.are.same({ "LeftButtonUp", "RightButtonUp" }, entry.button.clicks)
				entry.button.scripts.OnClick(entry.button, mouseButton or "LeftButton")
				return
			end
		end
		error("找不到按鈕：" .. text)
	end

	local function mouseDown(mouseButton)
		assert.are.equal("GLOBAL_MOUSE_DOWN", panel.event)
		panel.scripts.OnEvent(panel, "GLOBAL_MOUSE_DOWN", mouseButton)
	end

	it("還沒建立時，查詢與關閉都不報錯；建立後是關著的", function()
		Panel.hide()
		assert.is_false(Panel.isShown())
		create()
		assert.is_false(Panel.isShown())
		assert.is_false(panel.shown)
	end)

	it("類型排兩欄，場次與清除各佔一列，高度跟著內容", function()
		create()
		toggle(list)
		local shown = {}
		for index, entry in ipairs(visibleButtons()) do
			shown[index] = { entry[1], entry[2], entry[3], entry[4] }
		end
		assert.are.same({
			{ "T1", 8, 28, 142 },
			{ "T2", 150, 28, 142 },
			{ "T3", 8, 48, 142 },
			{ "S1", 8, 77, 284 },
			{ "S2", 8, 97, 284 },
			{ "clear", 8, 126, 284 },
		}, shown)
		assert.are.equal(300, panel.width)
		assert.are.equal(154, panel.height)
	end)

	it("現在選的項目用金色字並墊底色，其餘白字；只有類型有圖示", function()
		create()
		toggle(list)
		for _, entry in ipairs(visibleButtons()) do
			local button = entry.button
			local checked = entry[1] == "T1" or entry[1] == "S2"
			assert.are.same(checked and { 1, 0.82, 0 } or { 1, 1, 1 }, button.text.color)
			assert.are.equal(checked, button.background.shown)
			local isType = string.sub(entry[1], 1, 1) == "T"
			assert.are.equal(isType, button.icon.shown)
			if isType then
				assert.are.equal("icon" .. string.sub(entry[1], 2), button.icon.texture)
			end
		end
	end)

	it("左鍵選了就關掉面板，並交出那一項；清除交出 reset", function()
		create()
		local content = model(2)
		for _, text in ipairs({ "T2", "S1", "clear" }) do
			toggle(list, content)
			click(text)
			assert.is_false(Panel.isShown())
			assert.is_false(panel.shown)
		end
		assert.are.equal(content.types[2], chosen[1])
		assert.are.equal(content.sessions[1], chosen[2])
		assert.are.same({ reset = true }, chosen[3])
	end)

	it("在按鈕或空白處按右鍵只關面板，不選", function()
		create()
		toggle(list)
		click("T2", "RightButton")
		assert.is_false(Panel.isShown())
		toggle(list)
		panel.scripts.OnMouseUp(panel, "LeftButton")
		assert.is_true(Panel.isShown())
		panel.scripts.OnMouseUp(panel, "RightButton")
		assert.is_false(Panel.isShown())
		assert.are.same({}, chosen)
	end)

	it("同一個列表再呼叫一次就關，別的列表則換過去", function()
		create()
		toggle(list)
		toggle(list)
		assert.is_false(Panel.isShown())
		toggle(list)
		toggle(other)
		assert.is_true(Panel.isShown())
		assert.are.equal(other.frame, panel.points[1][2])
	end)

	it("點別處關掉，點在面板上不關", function()
		create()
		toggle(list)
		panel.mouseOver = true
		mouseDown("LeftButton")
		assert.is_true(Panel.isShown())
		panel.mouseOver = false
		mouseDown("LeftButton")
		assert.is_false(Panel.isShown())
	end)

	it("在同一個列表上按右鍵，按下時關掉，放開時不會又打開；下一次照常打開", function()
		create()
		toggle(list)
		list.frame.mouseOver = true
		mouseDown("RightButton")
		assert.is_false(Panel.isShown())
		toggle(list)
		assert.is_false(Panel.isShown())
		mouseDown("RightButton")
		toggle(list)
		assert.is_true(Panel.isShown())
	end)

	it("讀不到滑鼠在不在面板上時不關；讀不到在不在列表上時照關，不記是誰的", function()
		create()
		toggle(list)
		-- 用 false、true 扮演受限制值，沒先確認讀得到就拿來判斷的話，結果會相反。
		_G.issecretvalue = function(value)
			return value == false
		end
		mouseDown("LeftButton")
		assert.is_true(Panel.isShown())
		_G.issecretvalue = function(value)
			return value == true
		end
		list.frame.mouseOver = true
		mouseDown("RightButton")
		assert.is_false(Panel.isShown())
		toggle(list)
		assert.is_true(Panel.isShown())
	end)

	it("按下後沒有在列表上放開，下一次按右鍵照常打開", function()
		create()
		toggle(list)
		list.frame.mouseOver = true
		mouseDown("RightButton")
		mouseDown("RightButton")
		toggle(list)
		assert.is_true(Panel.isShown())
	end)

	it("場次最多列八場，其餘用滾輪捲動，捲到頭尾就停；重新打開從頭開始", function()
		create()
		toggle(list, model(12))
		local function range()
			local texts = sessionTexts()
			assert.are.equal(8, #texts)
			return texts[1] .. "-" .. texts[8]
		end
		assert.are.equal("S1-S8", range())
		panel.scripts.OnMouseWheel(panel, -1)
		assert.are.equal("S2-S9", range())
		panel.scripts.OnMouseWheel(panel, -100)
		assert.are.equal("S5-S12", range())
		click("S12")
		assert.are.equal("S12", chosen[1].text)
		toggle(list, model(12))
		assert.are.equal("S1-S8", range())
		panel.scripts.OnMouseWheel(panel, 1)
		assert.are.equal("S1-S8", range())
	end)

	it("場次變少時，多出來的列收起", function()
		create()
		toggle(list, model(8))
		toggle(other, model(1))
		assert.are.same({ "S1" }, sessionTexts())
	end)

	it("面板寬跟著最寬的類型、場次、清除或標題", function()
		create()
		local content = model(2)
		content.types[1].text = string.rep("T", 16)
		toggle(list, content)
		assert.are.equal(392, panel.width)
		content = model(2)
		content.sessions[1].text = string.rep("S", 35)
		toggle(other, content)
		assert.are.equal(374, panel.width)
		Panel.toggle(list, string.rep("h", 36), model(2), function() end)
		assert.are.equal(384, panel.width)
		content = model(2)
		content.clearText = string.rep("c", 37)
		toggle(other, content)
		assert.are.equal(394, panel.width)
	end)

	it("左邊放得下就開在列表左邊，放不下才開在右邊", function()
		create()
		for left, expected in pairs({ [306] = "TOPRIGHT", [305] = "TOPLEFT" }) do
			list.frame.left = left
			toggle(list)
			assert.are.equal(expected, panel.points[1][1])
			assert.are.equal(list.frame, panel.points[1][2])
			toggle(list)
		end
	end)

	it("列表的位置讀不到時開在左邊", function()
		create()
		toggle(list)
		assert.are.equal("TOPRIGHT", panel.points[1][1])
		-- 用數字扮演受限制值，沒先確認讀得到就拿來比較的話，會開到右邊。
		list.frame.left = 10
		_G.issecretvalue = function(value)
			return value == 10
		end
		Panel.hide()
		toggle(list)
		assert.are.equal("TOPRIGHT", panel.points[1][1])
	end)
end)
