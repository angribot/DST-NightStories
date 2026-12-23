local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.99.14"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 澪无需击败藏影女王即可转化枯萎器官

最近更新：
- 澪能腐化雕塑时可以左键搬运
- 澪和达米能看到部分暗影生物的真名
- 澪和达米能听懂暗影收割者的低语
- 提升代码质量
- 包锅和厨师礼物包锅总能装下烹饪出的所有料理
- 暗影心房可以被腐化成附身暗影心房
- 澪转化枯萎器官和腐化影背包换上国王魔杖传送特效
- Civi 达到暗影亲和 3 以上时，亮茄魔杖弹射不再主动打向暗影生物
- 澪受到芜猴诅咒时保留梦魇之心
- 澪换人时暗影心房像身上物品一样掉出
- 修复澪腐化时有时没有音效的问题
- 优化澪腐化技能施法判定
- 澪可以徒手腐化更多目标
- Civi 随时可以转化红宝石和蓝宝石
- 澪可以转化枯萎钳爪、枯萎喉头和枯萎内脏
- Civi 滑冰时不能使用水晶共鸣
- 达米和澪的部分台词更贴合角色
- 注能黑暗图腾和注能光明图腾的范围特效更细密
- 影背包换上新外观
- 修复友爱戒指注能出的图腾不生效的问题
- 澪加速时国王魔杖显示暗影传送
- 友爱戒指、注能黑暗图腾和注能光明图腾换上新外观
- 澪可以从打开的容器里净化、腐化国王魔杖和吞噬附身暗影心房
- 澪吞噬附身暗影心房可获得梦魇之心
- 澪的加速改为消耗储存的梦魇值
- 澪可以净化和腐化国王魔杖
- 澪拥有梦魇之心后可以徒手腐化部分 Boss
- 收获的季节、雨神的眷恋和 THE 潮涌换上新外观
- 黑洞法杖换上带动画的新外观
]],
	[[
- Mio can transmute Blighted organs without defeating the Shrouded Queen

Recent Changes:
- Mio can carry figures with left click while she can corrupt them
- Mio and Dummy can see the true names of some shadow creatures
- Mio and Dummy can understand the Shadow Reaper's whispers
- Improve code quality
- The Cooker's Bundling Wrap and Cooker's Gift Wrap always fit everything they cook
- Shadow Atriums can be corrupted into Possessed Shadow Atriums
- Mio's Blighted organ transmutation and Night Pack corruption use the King's Staff teleport effect
- Civi's Brightshade Staff bounces no longer seek out shadow creatures at Shadow Affinity 3 or higher
- Mio keeps the Nightmare Heart through the Wonkey curse
- Mio's Shadow Atrium drops like carried items when she changes characters
- Fix Mio's corruption sometimes playing no sound
- Improve the cast checks for Mio's corruption
- Mio can corrupt more targets bare-handed
- Civi can convert Red and Blue Gems anywhere
- Mio can transmute the Blighted Claw, Blighted Larynx and Blighted Guts
- Civi can't use Crystal Resonance while ice skating
- Some of Dummy's and Mio's lines fit their characters better
- The Infused Dark Totem and Infused Light Totem show a finer range ring
- The Night Pack gets new art
- Fix totems infused from a Ring of Friendship staying inactive
- The King's Staff shows Shadowpoof for a boosted Mio
- The Ring of Friendship, Infused Dark Totem and Infused Light Totem get new art
- Mio can purify and corrupt the King's Staff and devour a Possessed Shadow Atrium from open containers
- Mio gains the Nightmare Heart by devouring a Possessed Shadow Atrium
- Mio's boost runs on stored Nightmare
- Mio can purify and corrupt the King's Staff
- Mio with the Nightmare Heart can corrupt some bosses without a staff
- Season of Harvest, Love of Rain and The Wetness get new art
- The Blackhole Staff gets new animated art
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
