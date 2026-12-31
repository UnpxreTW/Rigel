-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local TEMPLATE = "ObjectiveTrackerModuleHeaderTemplate"
local GAME_GLOBALS = {
	"CreateFrame",
	"Game13FontShadow",
	"NORMAL_FONT_COLOR",
	"NarrationUtil",
	"ObjectiveTrackerHeaderFont",
}

-- 假元件：只記下規格要看的呼叫，其餘方法什麼都不做。
local methods = {}

local function newWidget()
	return setmetatable({ scripts = {} }, {
		__index = function(_, name)
			return methods[name] or function() end
		end,
	})
end

function methods:SetScript(name, handler)
	self.scripts[name] = handler
end

function methods:SetPoint(point)
	self.point = point
end

function methods:SetSize(width, height)
	self.size = { width, height }
end

function methods:SetWidth(width)
	self.width = width
end

-- 假設換字型物件時，對齊方式也跟著換。
function methods:SetFontObject(font)
	self.font = font
	self.alignment = "CENTER"
end

function methods:SetJustifyH(alignment)
	self.alignment = alignment
end

function methods:SetTextColor(red, green, blue)
	self.color = { red, green, blue }
end

function methods:SetAtlas(atlas)
	self.atlas = atlas
end

function methods:CreateTexture()
	return newWidget()
end

function methods:CreateFontString()
	return newWidget()
end

-- 按鈕要先設過圖，才取得到貼圖。
function methods:SetNormalTexture()
	self.normal = newWidget()
end

function methods:SetPushedTexture()
	self.pushed = newWidget()
end

function methods:GetNormalTexture()
	return rawget(self, "normal")
end

function methods:GetPushedTexture()
	return rawget(self, "pushed")
end

describe("Header", function()
	local Header, parent, templateExists, fromTemplate

	before_each(function()
		local private = {}
		for _, path in ipairs({ "Core/Layout.lua", "UI/Header.lua" }) do
			assert(loadfile(path))("Rigel", private)
		end
		Header = private.Header
		parent = {}
		templateExists = true
		fromTemplate = newWidget()
		fromTemplate.Text = newWidget()
		fromTemplate.MinimizeButton = newWidget()
		_G.CreateFrame = function(_, _, owner, template)
			if not template then
				local created = newWidget()
				created.owner = owner
				return created
			end
			assert(templateExists, "沒有這個樣板")
			assert.are.equal(TEMPLATE, template)
			assert.are.equal(parent, owner)
			return fromTemplate
		end
	end)

	after_each(function()
		for _, name in ipairs(GAME_GLOBALS) do
			_G[name] = nil
		end
	end)

	it("內建樣板能用時直接用，貼在父框左上角", function()
		local header = Header.create(parent)
		assert.are.equal(fromTemplate, header)
		assert.are.equal("TOPLEFT", header.point)
	end)

	it("樣板不存在時自己畫：大小固定，按收合鈕通知父框", function()
		templateExists = false
		local toggled = nil
		function parent.ToggleCollapsed(self)
			toggled = self
		end
		local header = Header.create(parent)
		assert.are_not.equal(fromTemplate, header)
		assert.are.equal("TOPLEFT", header.point)
		assert.are.equal(parent, header.owner)
		assert.are.same({ 260, 26 }, header.size)
		assert.are.equal(200, header.Text.width)
		assert.are.equal(header, header.MinimizeButton.owner)
		header.MinimizeButton.scripts.OnClick()
		assert.are.equal(parent, toggled)
	end)

	it("自己畫的收合鈕，展開時顯示收合的圖，收合時顯示展開的圖", function()
		templateExists = false
		local header = Header.create(parent)
		local button = header.MinimizeButton
		header:SetCollapsed(false)
		assert.are.equal("ui-questtrackerbutton-secondary-collapse", button:GetNormalTexture().atlas)
		assert.are.equal("ui-questtrackerbutton-secondary-collapse-pressed", button:GetPushedTexture().atlas)
		header:SetCollapsed(true)
		assert.are.equal("ui-questtrackerbutton-secondary-expand", button:GetNormalTexture().atlas)
		assert.are.equal("ui-questtrackerbutton-secondary-expand-pressed", button:GetPushedTexture().atlas)
	end)

	it("標題沿用內建分段標題的字型物件，不另外上色，靠左", function()
		_G.ObjectiveTrackerHeaderFont = {}
		_G.Game13FontShadow = {}
		for _, exists in ipairs({ true, false }) do
			templateExists = exists
			local text = Header.create(parent).Text
			assert.are.equal(_G.ObjectiveTrackerHeaderFont, text.font)
			assert.is_nil(rawget(text, "color"))
			assert.are.equal("LEFT", text.alignment)
		end
	end)

	it("沒有那個字型物件時退回 13 級字與金色", function()
		_G.Game13FontShadow = {}
		local text = Header.create(parent).Text
		assert.are.equal(_G.Game13FontShadow, text.font)
		assert.are.same({ 1, 0.82, 0 }, text.color)
		_G.NORMAL_FONT_COLOR = { r = 0.9, g = 0.8, b = 0.1 }
		assert.are.same({ 0.9, 0.8, 0.1 }, Header.create(parent).Text.color)
	end)

	it("收合鈕有旁白名稱；客戶端沒有旁白功能時不報錯", function()
		local header = Header.create(parent)
		Header.setNarrationName(header, "收合")
		_G.NarrationUtil = {}
		Header.setNarrationName(header, "收合")
		local named = nil
		_G.NarrationUtil.SetStaticName = function(button, name)
			named = { button, name }
		end
		Header.setNarrationName(header, "收合")
		assert.are.equal(header.MinimizeButton, named[1])
		assert.are.equal("收合", named[2])
	end)
end)
