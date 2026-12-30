-- SPDX-FileCopyrightText: 2026 Unpxre (GitHub: UnpxreTW)
-- SPDX-License-Identifier: Apache-2.0

-- 繁體中文字串表，也是基準表：其他語言查不到的字都從這裡取。
--
-- Note: 鍵名以用處開頭（例：`damageType…`）；字裡的 `%d` 會換成數字，翻譯時要留著。

---@type string, RigelNamespace
local _, private = ...

private.Locale.register("zhTW", {
	-- 外觀的可選項目
	numberPositionName = "名字那一行的右側",
	numberPositionBar = "疊在計量條上靠右",
	numberPositionOutside = "計量條右側外面",
	-- 統計類型
	damageTypeDamageDone = "輸出傷害",
	damageTypeDamagePerSecond = "每秒傷害",
	damageTypeHealingDone = "造成治療",
	damageTypeHealingPerSecond = "每秒治療",
	damageTypeAbsorbs = "吸收",
	damageTypeInterrupts = "斷法",
	damageTypeDispels = "驅散",
	damageTypeDamageTaken = "承受傷害",
	damageTypeAvoidableDamageTaken = "可避免的傷害",
	damageTypeDeaths = "死亡",
	damageTypeEnemyDamageTaken = "敵方承受傷害",
	-- 場次與右鍵面板
	sessionCurrent = "目前這場",
	sessionOverall = "整場",
	sessionNumbered = "戰鬥 %d",
	panelClearAll = "清除全部戰鬥資料（兩個列表一起）",
})
