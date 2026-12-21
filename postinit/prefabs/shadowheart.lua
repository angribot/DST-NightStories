local AddPrefabPostInit = AddPrefabPostInit
GLOBAL.setfenv(1, GLOBAL)

AddPrefabPostInit("shadowheart", function(inst)
	inst:AddTag("nightmarecorruptable")
end)
