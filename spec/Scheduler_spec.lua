-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local function load()
	local private = {}
	assert(loadfile("Core/Scheduler.lua"))("Rigel", private)
	return private.Scheduler
end

describe("Scheduler", function()
	local Scheduler = load()

	it("有變動時滿 0.2 秒才更新一次", function()
		local scheduler = Scheduler.new()
		assert.is_false(scheduler:tick(0.1, false))
		assert.is_true(scheduler:tick(0.1, false))
		assert.is_false(scheduler:tick(5, false))
	end)

	it("記下變動後再更新一次", function()
		local scheduler = Scheduler.new()
		scheduler:tick(0.2, false)
		assert.is_false(scheduler:tick(0.2, false))
		scheduler:markDirty()
		assert.is_true(scheduler:tick(0.1, false))
		assert.is_false(scheduler:tick(0.2, false))
	end)

	it("戰鬥中每 0.2 秒更新", function()
		local scheduler = Scheduler.new()
		scheduler:tick(0.2, true)
		assert.is_false(scheduler:tick(0.1, true))
		assert.is_true(scheduler:tick(0.1, true))
	end)

	it("脫離戰鬥後仍受限制就每 0.5 秒重試，不再受限制就停", function()
		local scheduler = Scheduler.new()
		scheduler:tick(0.2, false)
		scheduler:setRestricted(true)
		assert.is_false(scheduler:tick(0.4, false))
		assert.is_true(scheduler:tick(0.1, false))
		scheduler:setRestricted(false)
		assert.is_false(scheduler:tick(5, false))
	end)
end)
