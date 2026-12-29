-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

local Environment = dofile("spec/helpers/Environment.lua")

describe("Icon", function()
	local environment, Icon

	before_each(function()
		environment = Environment.new()
		environment:install()
		local private = {}
		for _, path in ipairs({ "Core/Readability.lua", "Core/Icon.lua" }) do
			assert(loadfile(path))("Rigel", private)
		end
		Icon = private.Icon
	end)

	after_each(function()
		environment:uninstall()
	end)

	it("職業圖示的材質名由小寫的職業代碼組成，沒有職業就沒有", function()
		assert.are.equal("classicon-deathknight", Icon.classAtlas("DEATHKNIGHT"))
		assert.is_nil(Icon.classAtlas(""))
		assert.is_nil(Icon.classAtlas(nil))
	end)

	it("專精圖示有編號才能用，受限制的編號當作能用", function()
		assert.is_true(Icon.hasSpecializationTexture(135))
		assert.is_true(Icon.hasSpecializationTexture(Environment.secret(0)))
		assert.is_false(Icon.hasSpecializationTexture(0))
		assert.is_false(Icon.hasSpecializationTexture(nil))
	end)
end)
