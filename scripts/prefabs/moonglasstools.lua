local function onunequip(inst, owner)
	owner.AnimState:Hide("ARM_carry")
	owner.AnimState:Show("ARM_normal")
	if inst:GetSkinBuild() ~= nil then
		owner:PushEvent("unequipskinneditem", inst:GetSkinName())
	end
end

local function MakeTool(build, action, tuning)
	local hammer = action == ACTIONS.HAMMER
	local symbol = "swap_" .. build
	local assets = { Asset("ANIM", "anim/" .. build .. ".zip") }

	local function onattack_moonglass(inst, attacker, target)
		inst.components.weapon.attackwear = target
				and target:IsValid()
				and (target:HasTag("shadow") or target:HasTag("shadowminion") or target:HasTag("shadowchesspiece") or target:HasTag("stalker") or target:HasTag("stalkerminion"))
				and tuning.SHADOW_WEAR
			or tuning.ATTACKWEAR
	end

	local function onequip(inst, owner)
		local skin_build = inst:GetSkinBuild()
		if skin_build then
			owner:PushEvent("equipskinneditem", inst:GetSkinName())
			owner.AnimState:OverrideItemSkinSymbol("swap_object", skin_build, symbol, inst.GUID, symbol)
		else
			owner.AnimState:OverrideSymbol("swap_object", build, symbol)
		end
		owner.AnimState:Show("ARM_carry")
		owner.AnimState:Hide("ARM_normal")
	end

	local function AddWeapon(inst)
		inst:AddComponent("weapon")
		inst.components.weapon:SetDamage(tuning.DAMAGE)
		inst.components.weapon:SetOnAttack(onattack_moonglass)
	end

	local function AddTool(inst)
		inst:AddComponent("tool")
		inst.components.tool:SetAction(action, tuning.EFFECTIVENESS)
		inst.components.tool:EnableToughWork(true)

		inst:AddComponent("finiteuses")
		inst.components.finiteuses:SetMaxUses(tuning.USES)
		inst.components.finiteuses:SetUses(tuning.USES)

		inst.components.finiteuses:SetOnFinished(inst.Remove)
		inst.components.finiteuses:SetConsumption(action, tuning.CONSUMPTION)
	end

	local function fn()
		local inst = CreateEntity()

		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddNetwork()

		MakeInventoryPhysics(inst)

		inst.AnimState:SetBank(build)
		inst.AnimState:SetBuild(build)
		inst.AnimState:PlayAnimation("idle")

		local swap = { sym_build = build, sym_name = symbol, bank = build }
		if hammer then
			inst:AddTag("hammer")
			MakeInventoryFloatable(inst, "med", 0.05, { 0.7, 0.4, 0.7 }, true, -13, swap)
		else
			inst:AddTag("sharp")
		end
		inst:AddTag("tool")
		inst:AddTag("weapon")
		if not hammer then
			MakeInventoryFloatable(inst, "med", 0.05, { 0.75, 0.4, 0.75 })
		end
		inst.entity:SetPristine()

		if not TheWorld.ismastersim then
			return inst
		end

		if hammer then
			AddWeapon(inst)
			inst:AddComponent("inventoryitem")
			AddTool(inst)
			MakeHauntableLaunch(inst)
			inst:AddComponent("inspectable")
		else
			AddTool(inst)
			AddWeapon(inst)
			inst:AddComponent("inspectable")
			inst:AddComponent("inventoryitem")
		end

		inst:AddComponent("equippable")
		inst.components.equippable:SetOnEquip(onequip)
		inst.components.equippable:SetOnUnequip(onunequip)

		if not hammer then
			MakeHauntableLaunch(inst)
			inst.components.floater:SetBankSwapOnFloat(true, -11, swap)
		end

		if rawget(_G, "EncodeDrawNameCode") then
			EncodeDrawNameCode(inst)
		end

		return inst
	end

	return Prefab("moon" .. build, fn, assets)
end

return MakeTool("glasshammer", ACTIONS.HAMMER, TUNING.MOONGLASSHAMMER), MakeTool("glasspickaxe", ACTIONS.MINE, TUNING.MOONGLASSPICKAXE)
