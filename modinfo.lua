local function zheng(zh, en)
	local LOC = {
		zh = zh,
		zht = zh,
	}
	return LOC[locale] or en
end

version = "1.98.1"
-- basic info --
name = zheng("暗夜故事集", "Night Stories")
author = zheng("鸭子乐园", "Ducklantis")
changelog = zheng(
	[[
- 澪加速状态下死亡需修复远古大门后才掉落纯粹恐惧
- 达米在远古大门修复后死亡掉落纯粹恐惧

最近更新：
- 注能光明图腾使环境理智恢复加倍、损失减半
- Civi 的等级改为可自由配置的水晶共鸣
]],
	[[
- Mio drops Pure Horror on a boosted death only after the Ancient Gateway is repaired
- Dummy drops Pure Horror on death after the Ancient Gateway is repaired

Recent Changes:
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
