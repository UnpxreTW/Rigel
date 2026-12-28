-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local function load()
	local private = {}
	assert(loadfile("Core/Layout.lua"))("Rigel", private)
	return private.Layout
end

describe("Layout", function()
	local Layout = load()

	it("高度跟著列數", function()
		assert.are.equal(26 + 6 + 5 * 30 + 4 * 6 + 2, Layout.sectionHeight(5, false))
		assert.are.equal(208 + 0.5 + 208, Layout.windowHeight(5, false))
		assert.are.equal(388 + 0.5 + 388, Layout.windowHeight(10, false))
	end)

	it("圓框看得到的底緣對齊計量條底緣，兩個客戶端各自的值", function()
		for isForever, overhang in pairs({ [false] = 0.5, [true] = 2 }) do
			local ringBottom = Layout.iconBottom(isForever, true) - (26 - 20) / 2
			assert.are.equal(-overhang, ringBottom + 0.5)
			assert.are.equal(-overhang, Layout.iconBottom(isForever, false))
		end
		assert.are.equal(30, Layout.ROW_HEIGHT)
	end)

	it("標頭與第一列隔 6，扣掉標頭底線凸出的 2 仍不相貼", function()
		local headerOverhang = 2
		assert.are.equal(6, Layout.HEADER_GAP)
		assert.is_true(Layout.HEADER_GAP - headerOverhang > 0)
	end)

	it("最後一列下面只留 2；列數為 0 不出負數；永恆版計量條凸出的部分放得下", function()
		local rowsEnd = 26 + 6 + 3 * 30 + 2 * 6
		assert.are.equal(rowsEnd + 2, Layout.sectionHeight(3, false))
		assert.are.equal(26 + 6 + 2, Layout.sectionHeight(0, false))
		assert.is_true(Layout.BOTTOM_PADDING >= Layout.GAUGE_OVERHANG_FOREVER)
	end)

	it("兩個列表之間看得到的空隙是 2，兩個客戶端各自補上計量條凸出量", function()
		for isForever, overhang in pairs({ [false] = 0.5, [true] = 2 }) do
			local gap = Layout.sectionGap(isForever)
			local lastRowToNextHeader = Layout.BOTTOM_PADDING + gap
			assert.are.equal(2, lastRowToNextHeader - overhang)
			assert.are.equal(208 * 2 + gap, Layout.windowHeight(5, isForever))
		end
	end)

	it("收合的列表只剩標頭", function()
		assert.are.equal(26, Layout.sectionHeight(5, true))
	end)
end)
