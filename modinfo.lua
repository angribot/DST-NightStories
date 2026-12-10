local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.69.4"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 达米的台词更贴合她的能力与性格
- 修复检查装有燃料的影背包时描述不对的问题

最近更新：
- 修复便携式衣柜在地图上不显示图标的问题
- 澪拥有更多专属台词
- 达米拥有自己的台词
- 灵魂剥离和 Civi 的转化配方显示描述
- 修复入侵溯源表白白进入冷却的问题
- 修复第二次机会表复活达米不消耗理智的问题
- 修复一些小问题
- 沃利可以直接给整组料理调味
]],
	[[
- Dummy's lines better match her abilities and personality
- Fix the wrong description of fuelled Night Packs

Recent Changes:
- Fix the Portable Wardrobe's missing minimap icon
- Mio has many more lines of her own
- Dummy has lines of her own
- Soul Split and Civi's transmute recipes show descriptions
- Fix the Backtrek Watch hack wasting its cooldown
- Fix the Second Chance Watch reviving Dummy without costing sanity
- Fix some minor issues
- Warly can season whole stacks of dishes directly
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
