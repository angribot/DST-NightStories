AddPrefabPostInit("buff_moistureimmunity", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	local debuff = inst.components.debuff
	local ondetached = debuff.ondetachedfn
	debuff:SetDetachedFn(function(inst, target)
		-- Vanilla prefabs/foodbuffs.lua:moisture_attach (768999): adds no immunity to creatures tagged wet
		if target.components.moistureimmunity ~= nil then
			target.components.moistureimmunity:RemoveSource(inst)
		end
		-- Vanilla prefabs/foodbuffs.lua:MakeBuff (768999): announces the end even while another source keeps the target immune
		if target.components.moistureimmunity ~= nil then
			inst:Remove()
		else
			ondetached(inst, target)
		end
	end)
end)
