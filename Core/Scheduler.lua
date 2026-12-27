-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 更新節流：有變動時更新一次，戰鬥中持續更新，間隔 0.2 秒；脫離戰鬥後值仍受限制時每 0.5 秒重試。

---@type string, RigelNamespace
local _, private = ...

---@class RigelScheduler
---@field elapsed number
---@field dirty boolean
---@field restricted boolean
local Scheduler = {}
Scheduler.__index = Scheduler
private.Scheduler = Scheduler

Scheduler.UPDATE_INTERVAL = 0.2
Scheduler.RETRY_INTERVAL = 0.5

---@return RigelScheduler
function Scheduler.new()
	return setmetatable({ elapsed = 0, dirty = true, restricted = false }, Scheduler)
end

function Scheduler:markDirty()
	self.dirty = true
end

---@param restricted boolean 這次更新看到的值是否仍受限制
function Scheduler:setRestricted(restricted)
	self.restricted = restricted
end

---@param elapsedSeconds number
---@param inCombat boolean
---@return boolean shouldRefresh
function Scheduler:tick(elapsedSeconds, inCombat)
	self.elapsed = self.elapsed + elapsedSeconds
	local interval
	if self.dirty or inCombat then
		interval = Scheduler.UPDATE_INTERVAL
	elseif self.restricted then
		interval = Scheduler.RETRY_INTERVAL
	end
	if not interval or self.elapsed < interval then
		return false
	end
	self.elapsed = 0
	self.dirty = false
	return true
end
