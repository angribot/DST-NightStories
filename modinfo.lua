local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "2.1.4"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 优化模组性能
- 修复达米的制作菜单刷新不及时的问题

最近更新：
- 澪的暗影传送用黑烟代替沙尘
- 修复达米能作祟已死亡或正在复活的玩家的问题
- 优化澪的自动充能性能
- 优化影背包的形态切换
- 达米的疯狂与启蒙状态判定与原版一致
- 达米的专属配方统一显示理智消耗
- 需要 Glassic API 4.99.5 或更高版本
- THE 潮涌不再打湿完全防水或免疫潮湿的角色及其随身物品
- 澪吃下噩梦燃料或纯粹恐惧后免疫潮湿
- 澪加速时身上干得更快
- 澪潮湿时梦魇值消耗加倍
- 澪不再自动烘干装备
- 澪可以手动为寒冰护符和晨星锤充能
- 澪不再为恐惧锁链、暗影收割者、亮茄剑和亮茄魔杖自动充能
- 修复螺旋桨自动充能恢复量过低的问题
- 修复澪为满耐久的书和南瓜灯充能时浪费燃料的问题
- 修复部分旧存档中黑洞法杖仍显示为已学会的问题
]],
	[[
- Improve mod performance
- Fix delayed updates in Dummy's crafting menu

Recent Changes:
- Mio's Shadowpoof replaces sand with black smoke
- Fix Dummy being able to haunt dead or reviving players
- Improve the performance of Mio's automatic refueling
- Improve Night Pack form switching
- Dummy follows vanilla insanity and enlightenment rules
- Dummy's character-specific recipes consistently display sanity costs
- Require Glassic API 4.99.5 or later
- The Wetness no longer soaks fully waterproof or moisture-immune characters or their belongings
- Mio becomes immune to wetness after eating Nightmare Fuel or Pure Horror
- Mio dries off faster while boosted
- Mio's Nightmare drains twice as fast while she is wet
- Mio no longer dries her gear automatically
- Mio can refuel the Chilled Amulet and Morning Star by hand
- Mio no longer refuels the Horror Chain, Shadow Reaper, Brightshade Sword, and Brightshade Staff automatically
- Fix the Iron Wind regaining too little from automatic refueling
- Fix Mio wasting fuel on full books and Pumpkin Lanterns
- Fix the Blackhole Staff still showing as learned in some old saves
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
