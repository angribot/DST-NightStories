local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "2.0.8"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 灵魂剥离 Ⅱ 改在暗影术基座解锁
- 调整达米的死亡掉落物

最近更新：
- 能源种类可以决定月影的形态
- 头盔不再锁定月影的形态
- 月影手动改变形态更快
- 提高月影的暗影等级
- 修复骑乘时月影无法改变形态的问题
- 修复月影有时无法召唤亮茄触手的问题
- 月影从纯粹辉煌和纯粹恐惧获得的充能减少
- 月影的能源用完后需要手动补充
- 修复武器化的颤音对月影无效的问题
- 改善与 Mods In Menu 的兼容性
- 适配新版本 Glassic API
- Civi 主动进入启蒙时不再刷新虚影
- Civi 主动进入疯狂时不再刷新暗影生物
- 完善澪的腐化施法判定
- 调整恐惧锁链的特效
- 修复收获的季节和 THE 潮涌作用位置错误的问题
- Civi 的等级改为可自由配置的水晶共鸣
- 澪吞噬附身暗影心房可获得梦魇之心
- 澪拥有梦魇之心后可以腐化部分 Boss 和暗影造物，并转化枯萎器官
- 澪的加速改为消耗储存的梦魇值
- 澪可以净化和腐化国王魔杖
- 黑洞法杖改在暗影术基座制作
- 调整月影、月光粉和梦魇之力的战斗平衡
- 重做月影、黑洞法杖、恐惧锁链、影背包、友爱戒指和魔术礼装的外观
- 新增月影皮肤“夜鹭”
- 重绘角色立绘、头像和名字
- 重绘 WX-78 的“农作物”皮肤
- 全面提升角色、物品、建筑和特效的清晰度
- 移除便携式衣柜
]],
	[[
- Soul Split Ⅱ is unlocked at the Shadowcraft Plinth
- Adjust Dummy's death drop

Recent Changes:
- The type of energy can set Lunar Shadow's state
- Helms no longer lock Lunar Shadow's state
- Lunar Shadow switches state faster by hand
- Raise Lunar Shadow's shadow level
- Fix Lunar Shadow being unable to switch state while riding
- Fix Lunar Shadow sometimes failing to summon Brightshade tentacles
- Lunar Shadow gains less charge from Pure Brilliance and Pure Horror
- Lunar Shadow needs a manual refill once its slot is empty
- Fix Weaponized Warble having no effect on Lunar Shadow
- Improve compatibility with Mods In Menu
- Adapt to the new version of Glassic API
- Civi's Lunacy no longer spawns Gestalts
- Civi's Insanity no longer spawns shadow creatures
- Refine the casting checks of Mio's corruption
- Adjust the Horror Chain effect
- Fix the area affected by Season of Harvest and The Wetness
- Civi's levels become configurable Crystal Resonance sockets
- Mio gains the Nightmare Heart by devouring a Possessed Shadow Atrium
- Mio with the Nightmare Heart can corrupt some bosses and shadow creations, and transmute Blighted organs
- Mio's boost runs on stored Nightmare
- Mio can purify and corrupt the King's Staff
- The Blackhole Staff is crafted at the Shadowcraft Plinth
- Rebalance Lunar Shadow, Lunar Powder, and Power of Nightmare
- Redesign Lunar Shadow, the Blackhole Staff, Horror Chain, Night Pack, Ring of Friendship, and Magic Dress
- Add the Night Heron skin for Lunar Shadow
- Redraw character portraits, avatars, and names
- Redraw WX-78's Crop skin
- Sharpen characters, items, structures, and visual effects
- Remove the Portable Wardrobe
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
