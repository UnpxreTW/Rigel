-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 高度與間隔的計算。高度只跟著選的列數與收合狀態，不跟著實際有幾名玩家。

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
