-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 高度、間隔、寬度與位置的計算。高度只跟著選的列數與收合狀態，不跟著實際有幾名玩家。
--
-- Important: 傳進來的數字都會拿來運算，受限制的值不能傳。

---@type string, RigelNamespace
local _, private = ...

---@class RigelLayout
local Layout = {}
private.Layout = Layout

Layout.HEADER_HEIGHT = 26
-- 列與列的間距。
Layout.ROW_SPACING = 6
-- 最後一列下面的留白。永恆版計量條的外框往下凸 2，剛好落在這個留白裡。
Layout.BOTTOM_PADDING = 2
Layout.ICON_SIZE = 20
-- 圖示到字與條的距離；要大於圓框超出圖示的寬度，框才不會蓋到名字。
Layout.ICON_GAP = 6
-- 圓框比圖示大一圈，比例約同內建社群清單（圖示 38、框 48）；遮罩內縮隨圖示等比縮小。
Layout.RING_SIZE = 26
Layout.MASK_INSET = 1.4
-- 圓框貼圖外緣的透明邊（量內建貼圖：96 像素中 2 像素）。
Layout.RING_EDGE_MARGIN = 0.5
-- 計量條看得到的底緣比列底低多少：計量條的外框凸出列外，兩個客戶端的美術不同。
Layout.GAUGE_OVERHANG_RETAIL = 0.5
Layout.GAUGE_OVERHANG_FOREVER = 2
-- 計量條的粗細。
Layout.BAR_HEIGHT = 12
-- 列的上半留給名字與數字的高度。
Layout.TEXT_HEIGHT = 18
-- 列高：文字加計量條、與圓框，取大者。
Layout.ROW_HEIGHT = math.max(Layout.TEXT_HEIGHT + Layout.BAR_HEIGHT, Layout.RING_SIZE)
-- 上面列表最後一列「看得到的」計量條底緣到下面列表標頭頂的空隙。
Layout.VISIBLE_SECTION_GAP = 2
-- 標頭與第一列的間隔。標頭底圖（永恆版那一套）的底線凸出標頭 2，永恆版看到的間隔是 4。
Layout.HEADER_GAP = 6
Layout.FALLBACK_WIDTH = 260

---圖示下緣相對列下緣的位移（往上為正），讓看得到的圓框底緣對齊計量條底緣。
---@param isForever boolean
---@param hasRing boolean 沒有圓框時是方形圖示自己對齊
---@return number
function Layout.iconBottom(isForever, hasRing)
	local overhang = Layout.gaugeOverhang(isForever)
	if not hasRing then
		return -overhang
	end
	local ringBottom = -overhang - Layout.RING_EDGE_MARGIN
	return ringBottom + (Layout.RING_SIZE - Layout.ICON_SIZE) / 2
end

---@param rowCount integer
---@param collapsed boolean
---@return number
function Layout.sectionHeight(rowCount, collapsed)
	if collapsed then
		return Layout.HEADER_HEIGHT
	end
	local rows = rowCount * Layout.ROW_HEIGHT + math.max(rowCount - 1, 0) * Layout.ROW_SPACING
	return Layout.HEADER_HEIGHT + Layout.HEADER_GAP + rows + Layout.BOTTOM_PADDING
end

---計量條看得到的底緣比列底低多少；兩個客戶端的計量條外框美術不同。
---@param isForever boolean
---@return number
function Layout.gaugeOverhang(isForever)
	return isForever and Layout.GAUGE_OVERHANG_FOREVER or Layout.GAUGE_OVERHANG_RETAIL
end

---兩個列表之間的版面間隔：上面的列表展開時，看得到的空隙正好是 `VISIBLE_SECTION_GAP`。
---列表底部已留的白算在裡面，計量條往下凸的部分要補回來。
---@param isForever boolean
---@return number
function Layout.sectionGap(isForever)
	return Layout.VISIBLE_SECTION_GAP + Layout.gaugeOverhang(isForever) - Layout.BOTTOM_PADDING
end

---整個框的高度固定是兩個列表都展開的高度，不因收合改變，框的上緣不必跟著移動。
---@param rowCount integer
---@param isForever boolean
---@return number
function Layout.windowHeight(rowCount, isForever)
	return Layout.sectionHeight(rowCount, false) * 2 + Layout.sectionGap(isForever)
end

-- 名字至少留這麼寬（約六個中文字）。
local MINIMUM_NAME_WIDTH = 70

-- 右側數字分欄靠右。數字可能是受限制的值，不能拿它的寬度來運算，所以欄距用固定值。
Layout.COLUMN_COUNT = 3
Layout.COLUMN_SPACING = 60
-- 完整數字長得多，欄距跟著加大。
Layout.COLUMN_SPACING_FULL = 80
-- 最左那一欄實際用到的寬度估計；名字可以伸到它左邊。
local LEFTMOST_WIDTH = 44
local LEFTMOST_WIDTH_FULL = 66

---分配右側的欄；名字不夠寬時省略每秒值，再不夠由名字自己截短。
---@param barWidth number 圖示右側可用的寬
---@param columnCount integer 要顯示幾欄
---@param hasSecondary boolean 其中一欄是附帶的每秒值；為真時至少兩欄
---@param fullNumbers boolean
---@return boolean showSecondary
---@return number spacing 欄距
---@return number reserved 右側數字佔掉的寬
function Layout.valueColumns(barWidth, columnCount, hasSecondary, fullNumbers)
	local spacing = fullNumbers and Layout.COLUMN_SPACING_FULL or Layout.COLUMN_SPACING
	local leftmost = fullNumbers and LEFTMOST_WIDTH_FULL or LEFTMOST_WIDTH
	local function reserved(count)
		if count < 1 then
			return 0
		end
		return spacing * (count - 1) + leftmost
	end
	if hasSecondary and barWidth - reserved(columnCount) < MINIMUM_NAME_WIDTH then
		return false, spacing, reserved(columnCount - 1)
	end
	return hasSecondary, spacing, reserved(columnCount)
end

-- 數字離列右緣的距離。
Layout.VALUE_INSET = 2
-- 名字與數字離列上緣的距離。
Layout.TEXT_TOP = 2
-- 數字在計量條右側外面時，計量條右緣到數字區的距離；要大於計量條的外框凸出的寬度。
Layout.OUTSIDE_GAP = 6
-- 名字與同一行數字之間的距離。
local NAME_GAP = 4

---@class RigelNumberPlacement
---@field valuePoint string 數字欄用來定位的點
---@field rowPoint string 對到列上的點
---@field valueOffset number 數字欄的垂直位移
---@field nameRight number 名字右緣相對列右緣的位移
---@field barRight number 計量條右緣相對列右緣的位移

---數字放在哪裡，以及名字與計量條各要讓出多少。
---Note: 每次呼叫都會建一張表；同一個列表的每一列結果相同，呼叫端算一次重複用。
---@param position string `Appearance.NUMBER_POSITIONS` 各項的 `value`；不認得的照名字那一行
---@param reserved number 數字佔掉的寬
---@return RigelNumberPlacement
function Layout.numberPlacement(position, reserved)
	if position == "bar" or position == "outside" then
		local barRight = 0
		if position == "outside" and reserved > 0 then
			barRight = -(Layout.VALUE_INSET + reserved + Layout.OUTSIDE_GAP)
		end
		return {
			valuePoint = "RIGHT",
			rowPoint = "BOTTOMRIGHT",
			-- 對齊計量條的中線。
			valueOffset = Layout.BAR_HEIGHT / 2,
			nameRight = -Layout.VALUE_INSET,
			barRight = barRight,
		}
	end
	return {
		valuePoint = "TOPRIGHT",
		rowPoint = "TOPRIGHT",
		valueOffset = -Layout.TEXT_TOP,
		nameRight = -(Layout.VALUE_INSET + reserved + NAME_GAP),
		barRight = 0,
	}
end

---@class RigelSpot
---@field right number 任務追蹤列表右緣，本插件框座標
---@field top number 任務追蹤列表上緣，本插件框座標
---@field width number

local function isPositive(value)
	return type(value) == "number" and value > 0
end

---把任務追蹤列表的位置換成本插件框座標；沒有可用的位置回傳 nil。
---@param right number|nil 任務追蹤列表的右緣，用它自己的座標系
---@param top number|nil
---@param width number|nil
---@param trackerScale number|nil
---@param windowScale number|nil
---@return RigelSpot|nil
function Layout.spot(right, top, width, trackerScale, windowScale)
	if type(right) ~= "number" or type(top) ~= "number" or not isPositive(width) then
		return nil
	end
	local ratio = 1
	if isPositive(trackerScale) and isPositive(windowScale) then
		ratio = trackerScale / windowScale
	end
	return { right = right * ratio, top = top * ratio, width = width * ratio }
end

---決定框要怎麼放。
---@param trackerExists boolean
---@param trackerVisible boolean
---@param current RigelSpot|nil 任務追蹤列表現在回報的位置
---@param remembered RigelSpot|nil 上一次看得到時記下的位置
---@return "tracker"|"remembered"|"fallback" mode 沒有記下的位置而暫用現在回報的位置時，也是 "remembered"
---@return RigelSpot|nil spot
function Layout.placement(trackerExists, trackerVisible, current, remembered)
	if not trackerExists then
		return "fallback", nil
	end
	if trackerVisible and current then
		return "tracker", current
	end
	-- 任務追蹤列表隱藏時，遊戲會重排畫面右側的介面，它回報的位置不可靠，以記住的為準。
	local spot = remembered or current
	if spot then
		return "remembered", spot
	end
	return "fallback", nil
end

-- 組成提示與右鍵面板的寬度。文字寬度由介面用實際字型量出來再傳進來。
local TOOLTIP_MAXIMUM_TITLE = 420
-- 圖示（18）、圖示後的間隔（4）、內距（左右各 8）、名稱與數字之間（4）。
local TOOLTIP_CHROME = 42
local TOOLTIP_MINIMUM_NAME = 165
local COLUMN_PADDING = 8
local PANEL_WIDTH = 300
local PANEL_MAXIMUM_WIDTH = 420

---每一欄至少放得下自己的標題與最寬的數字；整欄都沒有字的不佔寬。
---@param headingWidths number[]
---@param valueWidths number[] 各欄最寬數字的寬
---@return number[] columnWidths
function Layout.tooltipColumns(headingWidths, valueWidths)
	local widths = {}
	for column, headingWidth in ipairs(headingWidths) do
		local widest = math.max(headingWidth, valueWidths[column] or 0)
		widths[column] = widest > 0 and math.ceil(widest) + COLUMN_PADDING or 0
	end
	return widths
end

---提示的寬：名稱欄下限加各數字欄加留白；名字那一行更寬時跟著它。
---@param columnWidths number[]
---@param titleWidth number 最上面那行名字的寬
---@return number
function Layout.tooltipWidth(columnWidths, titleWidth)
	local columns = 0
	for _, width in ipairs(columnWidths) do
		columns = columns + width
	end
	local title = math.min(math.ceil(titleWidth) + 16, TOOLTIP_MAXIMUM_TITLE)
	return math.max(TOOLTIP_CHROME + TOOLTIP_MINIMUM_NAME + columns, title)
end

---面板的寬：兩欄各放得下最寬的類型名稱（加圖示 24 與間隔），單欄的列放得下自己的字；單欄最多撐到 420，兩欄不設上限。
---@param widestType number
---@param widestRow number
---@return number
function Layout.panelWidth(widestType, widestRow)
	local twoColumns = 2 * (math.ceil(widestType) + 28) + 16
	local oneColumn = math.min(math.ceil(widestRow) + 24, PANEL_MAXIMUM_WIDTH)
	return math.max(PANEL_WIDTH, twoColumns, oneColumn)
end
