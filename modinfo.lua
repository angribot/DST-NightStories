local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.100.0"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 全面提升角色、物品、建筑和特效的清晰度
- 重绘角色立绘、头像和名字
- 优化澪和达米的连衣裙
- 重绘梦魇之力的图标
- 调整月影、月光粉和梦魇之力的战斗平衡
- 修复拾荒尖盔的鼠标选取范围
]],
	[[
- Sharpen characters, items, structures, and visual effects
- Redraw character portraits, avatars, and names
- Refine Mio's and Dummy's dresses
- Redraw the Power of Nightmare icon
- Rebalance Lunar Shadow, Lunar Powder, and Power of Nightmare
- Fix the Scrappy Hatm's selection box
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
