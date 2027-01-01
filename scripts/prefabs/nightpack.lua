local CorruptionUtil = require("nightstories/corruptionutil")

local assets = {
	Asset("ANIM", "anim/nightpack.zip"),
	Asset("ANIM", "anim/ui_backpack_2x4.zip"),
	Asset("ANIM", "anim/ui_piggyback_2x6.zip"),
}

local prefabs = {
	"lanternlight",
	"shadow_puff",
	"pandorachest_reset",
	"atrium_portal_fx",
}

local NightPack = require("nightstories/nightpack")
local forms = NightPack.forms

local function GetState(inst)
	return NightPack.byid[inst._state:value()]
end

local function IsValidVictim(victim)
	return not (
			victim:HasTag("veggie")
			or victim:HasTag("structure")
			or victim:HasTag("wall")
			or victim:HasTag("balloon")
			or victim:HasTag("soulless")
			or victim:HasTag("groundspike")
			or victim:HasTag("smashable")
		) and ((victim.components.combat ~= nil and victim.components.health ~= nil) or victim.components.murderable ~= nil)
end

local function OnHealing(inst, data)
	local victim = data.inst
	if
		victim ~= nil
		and victim:IsValid()
		and (victim == inst or (not inst.components.health:IsDead() and IsValidVictim(victim) and victim.components.health:IsDead() and inst:IsNear(victim, 15)))
	then
		local epicmult = victim:HasTag("dualsoul") and 2 or (victim:HasTag("epic") and math.random(7, 8)) or 1
		if inst.components.health then
			inst.components.health:DoDelta(5 * epicmult)
		end
	end
end

local function OnEntityDeath(inst, data)
	if data.inst ~= nil and data.inst.components.lootdropper == nil then
		OnHealing(inst, data)
	end
end

local function OnStarvedTrapSouls(inst, data)
	local trap = data.trap
	if trap ~= nil and (data.numsouls or 0) > 0 and trap:IsValid() and inst:IsNear(trap, 15) then
		if inst.components.health then
			inst.components.health:DoDelta(5 * data.numsouls)
		end
	end
end

local function OnMurdered(inst, data)
	local victim = data.victim
	if victim ~= nil and victim:IsValid() and (not inst.components.health:IsDead() and IsValidVictim(victim)) then
		if inst.components.health then
			inst.components.health:DoDelta(5 * (data.stackmult or 1))
		end
	end
end

local function OnRedHaunt(inst, haunter)
	-- Vanilla brains/abigailbrain.lua:HauntAction (762172): has Abigail haunt targets too
	-- Vanilla actions.lua:ACTIONS.HAUNT.fn (762172): refuses targets tagged "haunted", which blocks repeat haunts
	if not haunter:HasTag("playerghost") then
		return false
	end
	-- Vanilla components/hauntable.lua:Hauntable:DoHaunt (762172): revives the ghost with this pack as the source after onhaunt returns
	inst._revivetask = inst:DoTaskInTime(0, function()
		inst._revivetask = nil
		inst:RenewState(nil, nil, nil, true)
	end)
	return true
end

local function ActivateListen(inst, owner)
	inst._onloot = function(_, data)
		OnHealing(owner, data)
	end
	inst._ondeath = function(_, data)
		OnEntityDeath(owner, data)
	end
	inst._ontrapsouls = function(_, data)
		OnStarvedTrapSouls(owner, data)
	end
	inst:ListenForEvent("entity_droploot", inst._onloot, TheWorld)
	inst:ListenForEvent("entity_death", inst._ondeath, TheWorld)
	inst:ListenForEvent("starvedtrapsouls", inst._ontrapsouls, TheWorld)
	inst:ListenForEvent("murdered", OnMurdered, owner)
end

local function RemoveListen(inst, owner)
	if inst._onloot then
		inst:RemoveEventCallback("entity_droploot", inst._onloot, TheWorld)
		inst:RemoveEventCallback("entity_death", inst._ondeath, TheWorld)
		inst:RemoveEventCallback("starvedtrapsouls", inst._ontrapsouls, TheWorld)
		inst:RemoveEventCallback("murdered", OnMurdered, owner)
		inst._onloot, inst._ondeath, inst._ontrapsouls = nil, nil, nil
	end
end

local function pickup(inst, owner)
	local item = FindPickupableItem(owner, TUNING.ORANGEAMULET_RANGE, false)
	if item == nil then
		return
	end

	local didpickup = false
	if item.components.trap ~= nil then
		item.components.trap:Harvest(owner)
		didpickup = true
	end

	if owner.components.minigame_participator ~= nil then
		local minigame = owner.components.minigame_participator:GetMinigame()
		if minigame ~= nil then
			minigame:PushEvent("pickupcheat", { cheater = owner, item = item })
		end
	end

	--Amulet will only ever pick up items one at a time. Even from stacks.
	SpawnPrefab("shadow_puff").Transform:SetPosition(item.Transform:GetWorldPosition())

	if not didpickup then
		local item_pos = item:GetPosition()
		if item.components.stackable ~= nil then
			item = item.components.stackable:Get()
		end

		owner.components.inventory:GiveItem(item, nil, item_pos)
	end
end

local function RemoveLight(inst)
	if inst._light ~= nil and inst._light:IsValid() then
		inst._light:Remove()
	end
	inst._light = nil
end

local function SetLight(inst, intensity, radius)
	if inst._light == nil or not inst._light:IsValid() then
		inst._light = SpawnPrefab("lanternlight")
	end
	inst._light.Light:SetIntensity(intensity)
	inst._light.Light:SetRadius(radius)
	inst._light.Light:SetFalloff(0.7)
	inst._light.entity:SetParent((inst.components.inventoryitem.owner or inst).entity)
end

local function OnFuelUpdate(inst)
	local percent = inst.components.fueled:GetPercent()
	SetLight(inst, Lerp(0.3, 0.5, percent), Lerp(1.75, 2.25, percent))
end

local function RefreshUsage(inst)
	inst.replica.inventoryitem:SerializeUsage()
end

local function OnDepleted(inst)
	inst:RenewState()
end

local function StartFuel(inst, percent)
	inst:AddTag("nofuelsocket")
	local fueled = inst:AddComponent("fueled")
	fueled.fueltype = FUELTYPE.NIGHTMARE
	fueled:InitializeFuelLevel(TUNING.NIGHTPACK_FUEL_CAPACITY)
	fueled:SetPercent(percent)
	fueled:SetDepletedFn(OnDepleted)
	fueled:SetUpdateFn(OnFuelUpdate)
	fueled:SetFirstPeriod(TUNING.TURNON_FUELED_CONSUMPTION, TUNING.TURNON_FULL_FUELED_CONSUMPTION)
	fueled.accepting = true
	fueled:StartConsuming()
end

local function EquipForm(inst, owner, state)
	if state == "red" and not owner:HasTag("equipmentmodel") then
		ActivateListen(inst, owner)
	elseif state == "orange" then
		inst.pickup_task = inst:DoPeriodicTask(forms[state].pickupinterval, pickup, nil, owner)
	elseif state == "dark" and owner.components.combat then
		owner.components.combat.externaldamagemultipliers:SetModifier(inst, forms[state].damagemult, "nightpack")
	elseif inst._light ~= nil and inst._light:IsValid() then
		inst._light.entity:SetParent(owner.entity)
	end
end

local function UnequipForm(inst, owner, state)
	if state == "red" then
		RemoveListen(inst, owner)
	elseif state == "orange" then
		inst.pickup_task:Cancel()
		inst.pickup_task = nil
	elseif state == "dark" and owner.components.combat then
		owner.components.combat.externaldamagemultipliers:RemoveModifier(inst, "nightpack")
	elseif inst._light ~= nil and inst._light:IsValid() then
		inst._light.entity:SetParent(inst.entity)
	end
end

local function Dapperness(inst)
	local _, jewel_count = inst.components.container:Has("lunar_seed", 1)
	return math.max(-TUNING.CRAZINESS_SMALL, TUNING.LUNAR_SEED_DAPPERNESS * jewel_count)
end

local function EnterForm(inst, state)
	if state == "red" then
		local hauntable = inst.components.hauntable
		inst._oldhaunt = { fn = hauntable.onhaunt, value = hauntable.hauntvalue, persist = hauntable.no_wipe_value }
		hauntable:SetOnHauntFn(OnRedHaunt)
		hauntable:SetHauntValue(TUNING.HAUNT_INSTANT_REZ)
	elseif state == "blue" or state == "opal" then
		inst._wasfridge = inst:HasTag("fridge")
		inst._wasnocool = inst:HasTag("nocool")
		inst:AddTag("fridge")
		inst:AddOrRemoveTag("nocool", state == "blue")
	elseif state == "purple" then
		inst._olddapperfn = inst.components.equippable.dapperfn
		inst.components.equippable:SetDappernessFn(Dapperness)
	elseif state == "yellow" then
		inst._oldspeed = inst.components.equippable.walkspeedmult
		inst.components.equippable.walkspeedmult = forms[state].walkspeedmult
	elseif state == "light" then
		SetLight(inst, 0.5, 3)
	elseif forms[state].fuel then
		StartFuel(inst, forms[state].fuel)
	end
end

local function ExitForm(inst, state)
	if state == "red" then
		if inst._revivetask then
			inst._revivetask:Cancel()
			inst._revivetask = nil
		end
		local hauntable = inst.components.hauntable
		hauntable:SetOnHauntFn(inst._oldhaunt.fn)
		hauntable.hauntvalue = inst._oldhaunt.value
		hauntable.no_wipe_value = inst._oldhaunt.persist
		inst._oldhaunt = nil
	elseif state == "blue" or state == "opal" then
		inst:AddOrRemoveTag("fridge", inst._wasfridge)
		inst:AddOrRemoveTag("nocool", inst._wasnocool)
		inst._wasfridge, inst._wasnocool = nil, nil
	elseif state == "purple" then
		inst.components.equippable:SetDappernessFn(inst._olddapperfn)
		inst._olddapperfn = nil
	elseif state == "yellow" then
		inst.components.equippable.walkspeedmult = inst._oldspeed
		inst._oldspeed = nil
	elseif state == "light" then
		RemoveLight(inst)
	elseif forms[state].fuel then
		local depleted = inst.components.fueled:IsEmpty()
		inst.components.fueled:SetUpdateFn(nil)
		inst:RemoveComponent("fueled")
		-- Vanilla components/fueled.lua:Fueled:DoDelta (770015): publishes zero percent after the depletion callback returns.
		if depleted then
			inst:DoTaskInTime(0, RefreshUsage)
		else
			RefreshUsage(inst)
		end
		inst:RemoveTag("nofuelsocket")
		RemoveLight(inst)
	end
end

local function OnStateDirty(inst)
	inst.AnimState:SetSymbolLightOverride("orb", inst:GetState() ~= nil and 1 or 0)
	inst:PushEvent("inventoryitem_updatetooltip")
end

local function ChangeForm(inst, state, blighted)
	local old = inst:GetState()
	inst.components.timer:StopTimer("state_change")
	if old == state and not blighted then
		return
	end

	local owner = inst.components.equippable:IsEquipped() and inst.components.inventoryitem.owner
	if old ~= state and old then
		if owner then
			UnequipForm(inst, owner, old)
		end
		ExitForm(inst, old)
	end
	local hauntable = inst.components.hauntable
	if old ~= state and hauntable:IsHaunted() then
		hauntable:StopHaunt()
	end

	local form = forms[state]
	inst:AddOrRemoveTag("nightpack_blighted", blighted)
	if old == state then
		-- Vanilla netvars.lua:netvar:set_local (770015): forces the next set to notify clients even if only the blight tag changed.
		inst._state:set_local(form.id)
	end
	inst._state:set(form and form.id or 0)

	local image = form and form.fuel and "fuel" or state
	local name = image and "nightpack_" .. image or "nightpack"
	if old ~= state then
		inst.components.inventoryitem:ChangeImageName(image and name or nil)
		inst.MiniMapEntity:SetIcon(name .. ".tex")
		inst.AnimState:PlayAnimation(image or "anim")
		if state then
			EnterForm(inst, state)
			if owner then
				EquipForm(inst, owner, state)
			end
		end
	end
	inst.drawnameoverride = not blighted and rawget(_G, "EncodeStrCode") and EncodeStrCode({ content = "NAMES." .. name:upper() }) or nil
	OnStateDirty(inst)
end

local function BlightedName(inst, name)
	return inst:HasTag("nightpack_blighted") and subfmt(STRINGS.NAMES.NIGHTPACK_BLIGHTED, { backpack = name }) or name
end

local function BaseDisplayName(inst)
	local state = inst:GetState()
	return state and STRINGS.NAMES["NIGHTPACK_" .. state:upper()] or STRINGS.NAMES.NIGHTPACK
end

local function DisplayNameFn(inst)
	return BlightedName(inst, BaseDisplayName(inst))
end

local function ImmortalDisplayNameFn(inst)
	inst:DoTaskInTime(FRAMES, function()
		inst.displaynamefn = function()
			return BlightedName(inst, subfmt(STRINGS.NAMES["IMMORTAL_BACKPACK"], { backpack = BaseDisplayName(inst) }))
		end
	end)
end

local function GetWidget(state)
	return forms[state] and forms[state].widget or "backpack"
end

local function Expand(inst, widget)
	inst:AddTag("nightpack_expanded")
	inst.components.container:WidgetSetup(widget)
end

-- Vanilla components/container.lua:Container:SetNumSlots (770015): a container cannot shrink.
local function Resize(inst, widget, blighted)
	local owner = inst.components.inventoryitem.owner
	local container = inst.components.container
	local isopen = container:IsOpen()
	local newpack = SpawnPrefab("nightpack", inst.skinname, inst.skin_id)
	local destination = newpack.components.container
	if widget ~= "backpack" then
		Expand(newpack, widget)
	end
	if owner ~= nil then
		if owner.components.inventory ~= nil then
			owner.components.inventory:Unequip(EQUIPSLOTS.BODY)
			owner.components.inventory:Equip(newpack)
			if not isopen then
				destination:Close()
			end
		end
	else
		newpack.Transform:SetPosition(inst.Transform:GetWorldPosition())
	end

	if blighted then
		CorruptionUtil.PlayCorruptionFx(newpack)
	end
	local compress = destination:GetNumSlots() < container:GetNumSlots()
	for _, slot, item in sorted_pairs(container.slots) do
		if not compress then
			destination:GiveItem(item, slot)
		elseif not destination:IsFull() or owner == nil then
			destination:GiveItem(item)
		else
			owner.components.inventory:GiveItem(item, nil, owner:GetPosition())
		end
	end

	local immortal = inst:HasTag("keepfresh") and newpack.setImmortal
	inst:Remove()
	if immortal then
		newpack:setImmortal()
		ImmortalDisplayNameFn(newpack)
	end
	return newpack
end

local function RenewState(inst, state, isdummy, blighted, force)
	if inst:HasTag("nightpack_blighted") and not (blighted or force) then
		return
	end

	local widget = GetWidget(state)
	if widget ~= GetWidget(inst:GetState()) then
		inst = Resize(inst, widget, blighted)
	elseif blighted then
		CorruptionUtil.PlayCorruptionFx(inst)
	end

	ChangeForm(inst, state, blighted)
	if state and not blighted then
		local fx = SpawnPrefab("pandorachest_reset")
		if fx ~= nil then
			fx.entity:SetParent((inst.components.inventoryitem.owner or inst).entity)
		end
		local form = forms[state]
		inst.SoundEmitter:PlaySound(form.fuel and "dontstarve/common/nightmareAddFuel" or "dontstarve/common/telebase_gemplace")
		if form.duration then
			inst.components.timer:StartTimer("state_change", form.duration * (isdummy and TUNING.NIGHTPACK_DUMMY_DURATION_MULT or 1))
		end
	end
	return inst
end

local function CorruptWithGem(inst, state)
	if not NightPack.CanBlight(state) or (inst:HasTag("nightpack_blighted") and inst:GetState() == state) then
		return false
	end
	return inst:RenewState(state, false, true) ~= nil
end

local function OnGemTrade(inst, gemtype, isdummy)
	inst:RenewState(gemtype, isdummy)
end

local function onequip(inst, owner)
	if not owner:HasTag("equipmentmodel") then
		inst.components.container:Open(owner)
	end
	EquipForm(inst, owner, inst:GetState())
end

local function onunequip(inst, owner)
	inst.components.container:Close(owner)
	UnequipForm(inst, owner, inst:GetState())
end

local function OnPreLoad(inst, data)
	local state = data and data._state
	local form = forms[state]
	if form then
		if form.widget then
			Expand(inst, form.widget)
		end
		ChangeForm(inst, state, data.blighted and form.blight)
	end
end

local function OnSave(inst, data)
	data._state = inst:GetState()
	data.blighted = inst:HasTag("nightpack_blighted") or nil
end

local function on_timerdone(inst, data)
	if data.name == "state_change" then
		inst:RenewState()
	end
end

local function OnEntityReplicated(inst)
	-- Vanilla entityreplica.lua:EntityScript:ReplicateEntity (770015): initial tags are available before OnEntityReplicated.
	-- Vanilla prefabs/container_classified.lua:InitializeSlots (770015): slots cannot be reinitialized after RegisterNetListeners.
	inst.replica.container:WidgetSetup(GetWidget(inst:HasTag("nightpack_expanded") and "green" or inst:GetState()))
	OnStateDirty(inst)
end

local function getstatus(inst)
	local state = inst:GetState()
	return state and (forms[state].fuel and "FUEL" or state:upper())
end

local function fn()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("nightpack")
	inst.AnimState:SetBuild("nightpack")
	inst.AnimState:PlayAnimation("anim")
	inst.AnimState:SetSymbolMultColour("shadow", 1, 1, 1, 0.75)

	inst.MiniMapEntity:SetIcon("nightpack.tex")

	inst:AddTag("backpack")
	inst:AddTag("waterproofer")

	inst.displaynamefn = DisplayNameFn

	inst._state = net_smallbyte(inst.GUID, "nightpack._state", "statedirty")

	inst.GetState = GetState

	inst.foleysound = "dontstarve/movement/foley/backpack"

	MakeInventoryFloatable(inst, "small", 0.1, 0.7)

	inst.entity:SetPristine()

	if not TheWorld.ismastersim then
		inst.OnEntityReplicated = OnEntityReplicated
		inst:ListenForEvent("statedirty", OnStateDirty)
		return inst
	end

	inst:AddComponent("inspectable")
	inst.components.inspectable.getstatus = getstatus

	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem.cangoincontainer = false

	inst:AddComponent("waterproofer")
	inst.components.waterproofer:SetEffectiveness(0)

	inst:AddComponent("equippable")
	inst.components.equippable.equipslot = EQUIPSLOTS.BODY
	inst.components.equippable:SetOnEquip(onequip)
	inst.components.equippable:SetOnUnequip(onunequip)

	inst:AddComponent("container")
	inst.components.container:WidgetSetup("backpack")

	inst:AddComponent("timer")
	inst:ListenForEvent("timerdone", on_timerdone)

	MakeHauntableLaunchAndDropFirstItem(inst)

	inst.OnGemTrade = OnGemTrade
	inst.CorruptWithGem = CorruptWithGem
	inst.RenewState = RenewState

	inst.OnSave = OnSave
	inst.OnPreLoad = OnPreLoad
	inst.OnRemoveEntity = RemoveLight

	inst:ListenForEvent("immortalchangenamedirty", function(_inst)
		if _inst:HasTag("keepfresh") and _inst.immortalchangename:value() then
			ImmortalDisplayNameFn(_inst)
		end
	end)

	inst.drawnameoverride = rawget(_G, "EncodeStrCode") and EncodeStrCode({ content = "NAMES.NIGHTPACK" })

	return inst
end

return Prefab("nightpack", fn, assets, prefabs)
