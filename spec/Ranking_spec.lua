-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local function load()
	local private = {}
	assert(loadfile("Core/Ranking.lua"))("Rigel", private)
	return private.Ranking
end

local function sources(count, localRank)
	local list = {}
	for index = 1, count do
		list[index] = { isLocalPlayer = index == localRank }
	end
	return list
end

local function ranks(rows)
	local result = {}
	for index, row in ipairs(rows) do
		result[index] = row.rank
	end
	return result
end

describe("Ranking", function()
	local Ranking = load()

	it("取前幾名，順序照回傳順序", function()
		assert.are.same({ 1, 2, 3 }, ranks(Ranking.select(sources(6, 2), 3, true)))
	end)

	it("自己不在前幾名時換到最後一列，名次是原本的位置", function()
		assert.are.same({ 1, 2, 6 }, ranks(Ranking.select(sources(8, 6), 3, true)))
	end)

	it("自己剛好是最後一列時不變", function()
		assert.are.same({ 1, 2, 3 }, ranks(Ranking.select(sources(8, 3), 3, true)))
	end)

	it("選擇不保留自己時，最後一列不換", function()
		assert.are.same({ 1, 2, 3 }, ranks(Ranking.select(sources(8, 6), 3, false)))
	end)

	it("人數少於列數、沒有自己、沒有人", function()
		assert.are.same({ 1, 2 }, ranks(Ranking.select(sources(2, 0), 5, true)))
		assert.are.same({ 1, 2, 3 }, ranks(Ranking.select(sources(5, 0), 3, true)))
		assert.are.same({}, ranks(Ranking.select({}, 3, true)))
	end)
end)
