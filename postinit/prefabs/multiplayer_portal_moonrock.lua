AddPrefabPostInit("multiplayer_portal_moonrock", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	inst:AddComponent("prototyper")
	inst.components.prototyper.trees = TUNING.PROTOTYPER_TREES.MOONORB_LOW
end)

GLOBAL.PROTOTYPER_DEFS.multiplayer_portal_moonrock = GLOBAL.PROTOTYPER_DEFS.moonrockseed
