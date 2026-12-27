AddPrefabPostInit("pocketwatch_recall", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	inst:AddComponent("fuelpocketwatch")
end)
