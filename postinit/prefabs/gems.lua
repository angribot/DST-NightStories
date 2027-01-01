local function add_tag(inst)
	inst:AddTag("nightpackgem")
end

for prefab in pairs(require("nightstories/nightpack").bygem) do
	AddPrefabPostInit(prefab, add_tag)
end
