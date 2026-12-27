AddPrefabPostInit("beargerfur_sack", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	if inst.components.preserver then
		inst.components.preserver:SetPerishRateMultiplier(0)
	end
end)
