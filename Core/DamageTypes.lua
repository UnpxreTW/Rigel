-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 內建 `Enum.DamageMeterType` 的 11 種統計類型，依列舉值排列。

---@type string, RigelNamespace
local _, private = ...
local localize = private.Locale.text

---@class RigelDamageType
---@field value integer `Enum.DamageMeterType` 的值
---@field name string 名稱
---@field icon string 面板上的圖示：遊戲內建圖示的完整路徑
---@field globalName? string 有值時優先用遊戲內建的同名字串
---@field perSecond? boolean 主要數字是每秒值（條長仍用總量，同內建視窗）
---@field noSecondary? boolean 沒有括號內的第二個數字；內建視窗對這些類型也不顯示每秒值
---@field keepsLocalPlayer? boolean 自己不在前幾名時換到最後一列
---@field suppressIcon? boolean 來源是敵方單位，不畫圖示（同內建視窗）
---@field isDeaths? boolean 逐次死亡紀錄，數字是死亡時間

local function define(value, name, icon, traits)
	local damageType = traits or {}
	damageType.value = value
	damageType.name = name
	damageType.icon = "Interface\\Icons\\" .. icon
	return damageType
end

---@class RigelDamageTypes
local DamageTypes = {}
private.DamageTypes = DamageTypes

---@type RigelDamageType[]
DamageTypes.ORDERED = {
	define(0, localize("damageTypeDamageDone"), "ability_warrior_savageblow", { keepsLocalPlayer = true }),
	define(1, localize("damageTypeDamagePerSecond"), "ability_dualwield", {
		keepsLocalPlayer = true,
		perSecond = true,
	}),
	define(2, localize("damageTypeHealingDone"), "spell_holy_surgeoflight", { keepsLocalPlayer = true }),
	define(3, localize("damageTypeHealingPerSecond"), "spell_holy_guardianspirit", {
		keepsLocalPlayer = true,
		perSecond = true,
	}),
	define(4, localize("damageTypeAbsorbs"), "spell_holy_sealofsacrifice", {
		keepsLocalPlayer = true,
		globalName = "DAMAGE_METER_TYPE_ABSORBS",
	}),
	define(5, localize("damageTypeInterrupts"), "ability_thunderclap", { keepsLocalPlayer = true, noSecondary = true }),
	define(6, localize("damageTypeDispels"), "inv_enchant_voidsphere", { keepsLocalPlayer = true, noSecondary = true }),
	define(7, localize("damageTypeDamageTaken"), "ability_defend", { keepsLocalPlayer = true }),
	define(8, localize("damageTypeAvoidableDamageTaken"), "ability_rogue_feigndeath", {
		keepsLocalPlayer = true,
		globalName = "DAMAGE_METER_TYPE_AVOIDABLE_DAMAGE_TAKEN",
	}),
	define(9, localize("damageTypeDeaths"), "inv_misc_bone_skull_02", { isDeaths = true }),
	define(10, localize("damageTypeEnemyDamageTaken"), "ability_hunter_focusedaim", { suppressIcon = true }),
}

---@param value any
---@return RigelDamageType|nil
function DamageTypes.find(value)
	for _, damageType in ipairs(DamageTypes.ORDERED) do
		if damageType.value == value then
			return damageType
		end
	end
	return nil
end

---@param damageType RigelDamageType
---@return string
function DamageTypes.nameOf(damageType)
	local builtIn = damageType.globalName and _G[damageType.globalName]
	if type(builtIn) == "string" then
		return builtIn
	end
	return damageType.name
end
