-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- Note: 受限制值的替身攔不到三種誤用：判真假（`if value`、`value or x`）、與其他型別或自己做 `==`、
-- 當 table 的鍵（`cache[value]`）。這三種只能逐處讀程式確認，規格通過不代表沒有。

local Environment = dofile("spec/helpers/Environment.lua")

local function load()
	local private = {}
	assert(loadfile("Core/Readability.lua"))("Rigel", private)
	return private.Readability
end

describe("Readability", function()
	local Readability = load()
	local environment

	before_each(function()
		environment = Environment.new()
		environment:install()
	end)

	after_each(function()
		environment:uninstall()
	end)

	it("一般的值、nil 與沒有參數都可讀", function()
		assert.is_true(Readability.isReadable(1, "文字", false))
		assert.is_true(Readability.isReadable(nil))
		assert.is_true(Readability.isReadable())
	end)

	it("任一個值受限制就不可讀，不論排在哪裡", function()
		local secret = Environment.secret(1)
		assert.is_false(Readability.isReadable(secret))
		assert.is_false(Readability.isReadable(secret, 1))
		assert.is_false(Readability.isReadable(1, nil, secret))
	end)

	it("沒有 issecretvalue 時視為可讀", function()
		_G.issecretvalue = nil
		assert.is_true(Readability.isReadable(1, Environment.secret(2)))
	end)
end)

describe("受限制值的替身", function()
	local secret = Environment.secret(1)

	it("運算、比較、串接、取長度與取欄位都拋錯", function()
		for _, misuse in ipairs({
			function()
				return secret + 1
			end,
			function()
				return secret < Environment.secret(2)
			end,
			function()
				return secret == Environment.secret(1)
			end,
			function()
				return secret .. ""
			end,
			function()
				return #secret
			end,
			function()
				return secret.field
			end,
		}) do
			assert.has_error(misuse, "對受限制值做了運算")
		end
	end)
end)
