local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.68.5"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 暗夜剑不再能镶嵌水晶

最近更新：
- 修复装备月影时游戏崩溃的问题
- 修复猪王交易时偶发服务器崩溃的问题
- 修复给鸟笼喂整组食物掉落过多鸟粪的问题
- 鸟笼不再整组收走月亮碎片
- 猪王一次只收 1 条金腰带
- 蚁狮按贡品数量平息怒气
- 晾肉架补料后按数量折算晾干时间
- 修复晾肉架晒出超过堆叠上限的物品的问题
- 修复其他模组角色的理智光环失效的问题
- 幽灵不再为达米提供理智光环
- 修复大虚影不切换攻击目标的问题
- 修复部分已学配方在读档后丢失的问题
- 修复用月亮碎片给月影充能时显示为装填弹药的问题
- 月亮精华液变异的工具保留耐久
- 修复女王火炬的攻击有时不造成伤害的问题
- 修复包锅与厨师礼物包锅做出的彩虹糖豆偏少的问题
- 修复收获的季节消耗次数却没收到晾肉架物品的问题
- 晾肉巨架格子接受堆叠
- 收获的季节可以收获晾肉巨架
- 完全腐化的国王魔杖物品栏图标显示暗影特效
- 修复月影物品栏特效重叠或残留的问题
- Civi 的等级上限提升至 3 级
- Civi 2 级的喜爱食物改为蘑菇蛋糕
]],
	[[
- The Dark Sword no longer takes crystals

Recent Changes:
- Fix the game crashing when equipping the Lunar Shadow
- Fix a rare server crash when trading with the Pig King
- Fix the Birdcage dropping too much Guano for a stack of food
- The Birdcage no longer takes whole stacks of Moon Shards
- The Pig King takes one Golden Belt at a time
- The Antlion's rage calms by the amount of tribute
- Drying Racks prorate drying time when topped up
- Fix Drying Racks producing items over the stack limit
- Fix other modded characters' sanity auras not working
- Ghosts no longer give Dummy a sanity aura
- Fix Greater Gestalts not switching targets
- Fix some learned recipes disappearing after loading
- Fix Moon Shards showing as ammo when charging the Lunar Shadow
- Tools mutated by Steeped Lunar Essence keep their durability
- Fix the Queen's Torch's attacks sometimes dealing no damage
- Fix the Cooker's Bundling Wrap and Cooker's Gift Wrap making too few Jellybeans
- Fix the Season of Harvest spending a use without collecting Drying Rack items
- The Large Drying Rack accepts stacks
- The Season of Harvest harvests Large Drying Racks
- The fully corrupted King's Staff shows a shadow effect on its inventory icon
- Fix the Lunar Shadow's inventory effect stacking or lingering
- Raise Civi's level cap to 3
- Change Civi's level 2 favorite food to the Mushy Cake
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
