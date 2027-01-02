local cooking = require("cooking")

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

local function CookIngredients(container, doer)
	local ingredient_prefabs = {}
	for _, item in pairs(container.slots) do
		table.insert(ingredient_prefabs, item.prefab)
	end

	local cooker = doer:HasTag("masterchef") and "portablecookpot" or "cookpot"
	local keepspoilage = cooker == "portablecookpot"
	local product_prefab = cooking.CalculateRecipe(cooker, ingredient_prefabs)
	if product_prefab == "batnosehat" then
		return
	end

	local recipe = cooking.GetRecipe(cooker, product_prefab)
	-- Vanilla components/stewer.lua:Stewer:StartCooking (765779): copy of its product freshness from the ingredients' average
	local product_spoilage
	if (recipe.perishtime or 0) > 0 then
		local spoilage_total = 0
		local spoilage_n = 0
		for _, item in pairs(container.slots) do
			if item.components.perishable then
				spoilage_n = spoilage_n + 1
				spoilage_total = spoilage_total + item.components.perishable:GetPercent()
			end
		end
		product_spoilage = (spoilage_n <= 0 and 1) or (keepspoilage and spoilage_total / spoilage_n) or 1 - (1 - spoilage_total / spoilage_n) * 0.5
	end

	local lowest_stack = math.huge
	for _, item in pairs(container.slots) do
		lowest_stack = math.min(lowest_stack, item.components.stackable and item.components.stackable:StackSize() or 1)
	end

	-- Vanilla components/stewer.lua:Stewer:Harvest (762172): yields recipe.stacksize products per cook
	local product_count = lowest_stack * (recipe.stacksize or 1)
	local product = SpawnPrefab(product_prefab)
	local product_maxsize = product.components.stackable.maxsize

	for _, item in pairs(container.slots) do
		if item.components.stackable then
			item.components.stackable:Get(lowest_stack):Remove()
		else
			item:Remove()
		end
	end

	local slots_needed = math.max(container:GetNumSlots(), container:NumItems() + math.ceil(product_count / product_maxsize))
	removesetter(container, "numslots")
	container:SetNumSlots(slots_needed)
	makereadonly(container, "numslots")

	container.finishing_bundling = true
	while product do
		local size = math.min(product_count, product_maxsize)
		product.components.stackable:SetStackSize(size)
		if product.components.perishable then
			product.components.perishable:SetPercent(product_spoilage)
		end
		container:GiveItem(product)
		product_count = product_count - size
		product = product_count > 0 and SpawnPrefab(product_prefab) or nil
	end
end

-- Vanilla prefabs/bundle.lua:OnStartBundling (770015): the local callback that consumes one wrap is not exported
local function OnStartBundling(inst, doer)
	inst.components.stackable:Get():Remove()

	local bundler = doer.components.bundler
	local container = bundler.bundlinginst.components.container
	local overridden = rawget(bundler, "OnFinishBundling")
	local on_finish_bundling = bundler.OnFinishBundling
	local function OnFinishBundling(self, ...)
		if container:IsFull() then
			CookIngredients(container, doer)
		end
		return on_finish_bundling(self, ...)
	end
	bundler.OnFinishBundling = OnFinishBundling

	container.inst:ListenForEvent("onremove", function()
		if bundler.OnFinishBundling == OnFinishBundling then
			bundler.OnFinishBundling = overridden
		end
	end)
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
