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

	it("名字不夠寬時省略每秒欄", function()
		local columns = Layout.valueColumns
		local show, spacing, reserved = columns(234, 3, true, false)
		assert.is_true(show)
		assert.are.equal(60, spacing)
		assert.are.equal(164, reserved)
		show, spacing, reserved = columns(220, 3, true, false)
		assert.is_false(show)
		assert.are.equal(104, reserved)
		show, spacing, reserved = columns(234, 3, true, true)
		assert.is_false(show)
		assert.are.equal(80, spacing)
		assert.are.equal(146, reserved)
		assert.are.equal(0, select(3, columns(234, 0, false, false)))
	end)

	it("提示欄寬放得下標題，名稱欄有下限，整張表因此變寬", function()
		local columns = Layout.tooltipColumns({ 24, 24, 36 }, { 40, 30, 22 })
		assert.are.same({ 48, 38, 44 }, columns)
		assert.are.same({ 48, 0, 44 }, Layout.tooltipColumns({ 24, 0, 36 }, { 40, 0, 22 }))
		assert.are.equal(42 + 165 + 130, Layout.tooltipWidth(columns, 100))
		assert.are.equal(42 + 165 + 180, Layout.tooltipWidth({ 60, 60, 60 }, 100))
		assert.are.equal(416, Layout.tooltipWidth(columns, 400))
		assert.are.equal(420, Layout.tooltipWidth(columns, 900))
	end)

	it("面板寬度有下限，隨類型名稱或單欄文字變寬，單欄最多撐到 420", function()
		assert.are.equal(300, Layout.panelWidth(72, 200))
		assert.are.equal(2 * (150 + 28) + 16, Layout.panelWidth(150, 200))
		assert.are.equal(350 + 24, Layout.panelWidth(72, 350))
		assert.are.equal(420, Layout.panelWidth(72, 900))
	end)

	it("任務追蹤列表的位置依兩邊的縮放比例換算", function()
		local spot = Layout.spot(1000, 500, 260, 1.2, 1)
		assert.are.same({ right = 1200, top = 600, width = 312 }, spot)
		assert.are.same({ right = 500, top = 250, width = 130 }, Layout.spot(1000, 500, 260, 1, 2))
	end)

	it("缺任一個縮放值時位置不換算", function()
		local unscaled = { right = 1000, top = 500, width = 260 }
		assert.are.same(unscaled, Layout.spot(1000, 500, 260, nil, 2))
		assert.are.same(unscaled, Layout.spot(1000, 500, 260, 2, nil))
	end)

	it("缺位置或寬度為 0 時沒有可用的位置", function()
		assert.is_nil(Layout.spot(nil, 500, 260, 1, 1))
		assert.is_nil(Layout.spot(1000, 500, 0, 1, 1))
	end)

	it("看得到就貼著它；看不到沿用記住的位置；都沒有才用固定位置", function()
		local now = { right = 1, top = 2, width = 3 }
		local before = { right = 4, top = 5, width = 6 }
		local mode, spot = Layout.placement(true, true, now, before)
		assert.are.equal("tracker", mode)
		assert.are.equal(now, spot)
		mode, spot = Layout.placement(true, false, now, before)
		assert.are.equal("remembered", mode)
		assert.are.equal(before, spot)
		mode, spot = Layout.placement(true, false, now, nil)
		assert.are.equal("remembered", mode)
		assert.are.equal(now, spot)
		assert.are.equal("fallback", (Layout.placement(true, false, nil, nil)))
		assert.are.equal("fallback", (Layout.placement(false, false, nil, before)))
	end)

	it("數字在名字那一行時，名字讓開數字，計量條不變", function()
		assert.are.same({
			valuePoint = "TOPRIGHT",
			rowPoint = "TOPRIGHT",
			valueOffset = -2,
			nameRight = -(2 + 164 + 4),
			barRight = 0,
		}, Layout.numberPlacement("name", 164))
	end)

	it("數字疊在計量條上時，對齊計量條的中線，名字與計量條都不讓", function()
		assert.are.same({
			valuePoint = "RIGHT",
			rowPoint = "BOTTOMRIGHT",
			valueOffset = 12 / 2,
			nameRight = -2,
			barRight = 0,
		}, Layout.numberPlacement("bar", 104))
	end)

	it("數字在計量條右側外面時，計量條讓出數字的寬；沒有數字就不讓", function()
		assert.are.same({
			valuePoint = "RIGHT",
			rowPoint = "BOTTOMRIGHT",
			valueOffset = 12 / 2,
			nameRight = -2,
			barRight = -(2 + 104 + 6),
		}, Layout.numberPlacement("outside", 104))
		assert.are.equal(0, Layout.numberPlacement("outside", 0).barRight)
	end)

	it("數字在計量條那一行時，11 級字不碰到名字，也不超出列底", function()
		local fontSize = 11
		local nameBottom = Layout.ROW_HEIGHT - Layout.TEXT_TOP - fontSize
		for _, position in ipairs({ "bar", "outside" }) do
			local center = Layout.numberPlacement(position, 104).valueOffset
			assert.is_true(center + fontSize / 2 <= nameBottom)
			assert.is_true(center - fontSize / 2 >= 0)
		end
	end)

	it("不認得的數字位置照名字那一行", function()
		assert.are.same(Layout.numberPlacement("name", 164), Layout.numberPlacement("nowhere", 164))
	end)
end)
