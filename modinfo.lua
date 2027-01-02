local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "2.2.0"
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 恐惧锁链将攻击传递至所有相连的目标
- 恐惧锁链传递的攻击不再额外消耗武器耐久
- 修复恐惧锁链重复传递范围攻击的问题
- 月光粉和梦魇之力的追加攻击不再受距离限制
]],
	[[
- The Horror Chain spreads attacks to all connected targets
- Attacks spread by the Horror Chain no longer consume extra weapon durability
- Fix the Horror Chain spreading area attacks more than once
- Lunar Powder and Power of Nightmare follow-up attacks no longer have a range limit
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
		workshop = "workshop-2521851770",
		["GlassicAPI"] = false,
		["Glassic API - DEV"] = true,
	},
}
folder_name = folder_name or "workshop-"
if not folder_name:find("workshop-") then
	name = name .. " - DEV"
end
