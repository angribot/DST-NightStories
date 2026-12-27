AddPrefabPostInit("queen_torch", function(inst)
	inst:AddTag("rangedweapon")
	inst.projectiledelay = GLOBAL.FRAMES

	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	inst.components.weapon:SetRange(8, 10)
	inst.components.weapon:SetProjectile("ns_queen_torch_projectile")
end)
