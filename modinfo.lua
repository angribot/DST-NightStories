local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.100.3"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 微调角色立绘

最近更新：
- 重做恐惧锁链的外观
- 重绘皇帝的新衣
- 重绘华丽黄金斧头和华丽月光玻璃斧
- 重做魔术礼装的外观
- 移除便携式衣柜
- 重做月影的外观
- 新增月影皮肤“夜鹭”
- 月影改用核化液制作
- 重做黑洞法杖的外观
- 黑洞法杖改在暗影术基座制作
- 黑洞法杖的使用次数提高到 10 次
- 黑洞法杖可以用虚空修补套件修复
- 全面提升角色、物品、建筑和特效的清晰度
- 重绘角色立绘、头像和名字
- 优化澪和达米的连衣裙
- 重绘梦魇之力的图标
- 调整月影、月光粉和梦魇之力的战斗平衡
- 修复拾荒尖盔的鼠标选取范围
]],
	[[
- Refine character portraits

Recent Changes:
- Redesign the Horror Chain
- Redraw Emperor's New Clothes
- Redraw the Fanciful Luxury Axe and Fanciful Moon Glass Axe
- Redesign the Magic Dress
- Remove the Portable Wardrobe
- Redesign Lunar Shadow
- Add the Night Heron skin for Lunar Shadow
- Lunar Shadow is crafted with Nucleation Fluid
- Redesign the Blackhole Staff
- The Blackhole Staff is crafted at the Shadowcraft Plinth
- The Blackhole Staff has 10 uses
- The Blackhole Staff can be repaired with a Void Repair Kit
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
