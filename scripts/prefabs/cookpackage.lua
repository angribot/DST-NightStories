local CONTAINER = "cookpackage_container"

-- Vanilla prefabs/bundle.lua:MakeContainer (770015): copied the local factory to use the cooking wraps' own container widget
local function MakeContainer()
	local assets = {
		Asset("ANIM", "anim/ui_bundle_2x2.zip"),
	}

	local function fn()
		local inst = CreateEntity()

		inst.entity:AddTransform()
		inst.entity:AddNetwork()

		inst:AddTag("bundle")

		-- Vanilla prefabs/bundle.lua:MakeContainer (770015): the controller action prompt requires a blank name
		inst.name = " "

		inst.entity:SetPristine()

		if not TheWorld.ismastersim then
			return inst
		end

		inst:AddComponent("container")
		inst.components.container:WidgetSetup(CONTAINER)

		inst.persists = false

		return inst
	end

	return Prefab(CONTAINER, fn, assets)
end

-- Vanilla prefabs/bundle.lua:OnStartBundling (770015): the local callback that consumes one wrap is not exported
local function OnStartBundling(inst)
	inst.components.stackable:Get():Remove()
end

-- Vanilla prefabs/bundle.lua:MakeWrap (770015): copied to use a custom build with the original bundle's bank and output prefab
local function MakeWrap(name, bundle, fuel)
	local assets = {
		Asset("ANIM", "anim/" .. name .. ".zip"),
	}

	local prefabs = {
		name,
		CONTAINER,
	}

	local function fn()
		local inst = CreateEntity()

		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddNetwork()

		MakeInventoryPhysics(inst)

		inst.AnimState:SetBank(bundle)
		inst.AnimState:SetBuild(name)
		inst.AnimState:PlayAnimation("idle")

		inst.scrapbook_specialinfo = "BUNDLEWRAP"

		inst.entity:SetPristine()

		if not TheWorld.ismastersim then
			return inst
		end

		inst:AddComponent("stackable")
		inst.components.stackable.maxsize = TUNING.STACK_SIZE_MEDITEM

		inst:AddComponent("inspectable")
		inst:AddComponent("inventoryitem")
		inst.components.inventoryitem:SetSinks(true)

		inst:AddComponent("bundlemaker")
		inst.components.bundlemaker:SetBundlingPrefabs(CONTAINER, bundle)
		inst.components.bundlemaker:SetOnStartBundlingFn(OnStartBundling)

		inst:AddComponent("fuel")
		inst.components.fuel.fuelvalue = fuel

		MakeSmallBurnable(inst, TUNING.SMALL_BURNTIME)
		MakeSmallPropagator(inst)
		inst.components.propagator.flashpoint = 10 + math.random() * 5
		MakeHauntableLaunchAndIgnite(inst)

		return inst
	end

	return Prefab(name .. "wrap", fn, assets, prefabs)
end

return MakeContainer(), MakeWrap("cookgift", "gift", TUNING.TINY_FUEL), MakeWrap("cookpackage", "bundle", TUNING.MED_FUEL)
