local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.98.3"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 修复澪和 Civi 的移速加成异常
- 修复 Civi 复活时生命值过低的问题
- 水晶共鸣可延长更多模组的增益效果
- 修复注能光明图腾与部分模组的冲突

最近更新：
- 修复月影免除耐久消耗时仍扣除强化次数的问题
- 月影强化攻击的消耗计入全部攻击倍率
- 澪加速状态下死亡需修复远古大门后才掉落纯粹恐惧
- 达米在远古大门修复后死亡掉落纯粹恐惧
- 注能光明图腾使环境理智恢复加倍、损失减半
- Civi 的等级改为可自由配置的水晶共鸣
]],
	[[
- Fix incorrect speed bonuses for Mio and Civi
- Fix Civi reviving with too little health
- Crystal Resonance extends buffs from more mods
- Fix conflicts between the Infused Light Totem and other mods

Recent Changes:
- Fix Lunar Shadow spending buffed attacks on hits that cost no durability
- Lunar Shadow's buffed attack wear counts every damage multiplier
- Mio drops Pure Horror on a boosted death only after the Ancient Gateway is repaired
- Dummy drops Pure Horror on death after the Ancient Gateway is repaired
- The Infused Light Totem doubles environmental sanity gains and halves losses
- Civi's levels become configurable Crystal Resonance sockets
]]
)
description = zheng("版本: ", "Version: ")
	.. version
	.. zheng("\n\n本次更新:\n", "\n\nChanges:\n")
	.. changelog
	.. "\n"
	.. zheng("“黑夜将至，你准备好了吗？”", '"Night is coming, aren\'t you ready yet?"')

priority = 25

api_version = 10
dst_compatible = true
all_clients_require_mod = true

icon_atlas = "images/modicon.xml"
icon = "modicon.tex"

mod_dependencies = {
	{
		workshop = "workshop-2521851770", -- Glassic API
		["GlassicAPI"] = false,
		["Glassic API - DEV"] = true,
	},
}
folder_name = folder_name or "workshop-"
if not folder_name:find("workshop-") then
	name = name .. " - DEV"
end
