local function on_reroll(inst)
	local swapper = inst.components.seamlessplayerswapper
	-- Vanilla components/seamlessplayerswapper.lua:SeamlessPlayerSwapper:_StartSwap (768736): clears main_data before swapping back
	if swapper.swap_data.miotan and swapper.main_data.prefab == "miotan" then
		swapper.swap_data.miotan = nil
		inst.components.inventory:DropItem(GLOBAL.SpawnPrefab("shadowheart"), true, true)
	end
end

AddPrefabPostInit("wonkey", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	inst:ListenForEvent("ms_playerreroll", on_reroll)
end)
