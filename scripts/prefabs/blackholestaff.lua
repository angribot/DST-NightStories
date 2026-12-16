local assets = {
	Asset("ANIM", "anim/blackholestaff.zip"),
}

local prefabs = {

	blackhole = {
		"shadow_puff",
		"blackholestaff_fx",
	},
}

---------- BLACKHOLE STAFF ----------

local PICKUP_MUST_TAGS = { "_inventoryitem" }
local PICKUP_CANT_TAGS = {
	"INLIMBO",
	"NOCLICK",
	"irreplaceable",
	"knockbackdelayinteraction",
	"minesprung",
	"mineactive",
	"catchable",
	"fire",
	"spider",
	"cursed",
	"paired",
}
local function pickup(staff, target, pos)
	local caster = staff.components.inventoryitem.owner
	if caster == nil then
		return
	end

	local px, py, pz, prange, t_prefab = 0, 0, 0, 4, nil
	if target == nil and pos ~= nil then
		px, py, pz = pos:Get()
	elseif target == nil and pos == nil then
		px, py, pz = caster.Transform:GetWorldPosition()
	elseif target ~= nil and target == caster then
		px, py, pz = target.Transform:GetWorldPosition()
	elseif target ~= nil and target.components.inventoryitem then
		px, py, pz = target.Transform:GetWorldPosition()
		prange = 28
		t_prefab = target.prefab
	else
		return
	end

	local sanity = caster.components.sanity
	if sanity ~= nil and sanity:GetPercent() >= TUNING.BLACKHOLESTAFF_SANITY_THRESHOLD then
		prange = prange * TUNING.BLACKHOLESTAFF_RANGE_MULT
	end

	local ba = caster:GetBufferedAction()
	local ents = TheSim:FindEntities(px, py, pz, prange, PICKUP_MUST_TAGS, PICKUP_CANT_TAGS)
	--for i=1, #ents do
	for i, v in ipairs(ents) do
		if
			v.components.container == nil -- Containers are most likely sorted and placed by the player do not pick them up.
			and v.components.inventoryitem ~= nil
			and v.components.inventoryitem.canbepickedup
			and v.components.inventoryitem.cangoincontainer
			and not v.components.inventoryitem:IsHeld()
			and (v.components.bait == nil or v.components.bait.trap == nil) -- Do not steal baits.
			and (t_prefab == nil or (v.prefab == t_prefab))
			--local num = v.components.stackable and v.components.stackable.stacksize or 1
			and caster.components.inventory:CanAcceptCount(v, 60) > 0
			and (ba == nil or (ba.action ~= ACTIONS.PICKUP and ba.action ~= ACTIONS.CHECKTRAP) or ba.target ~= v)
		then
			local fx = SpawnPrefab("shadow_puff")
			if fx then
				fx.Transform:SetPosition(v.Transform:GetWorldPosition())
				fx.Transform:SetScale(0.7, 0.7, 0.7)
			end
			if v.components.stackable ~= nil then
				local num = caster.components.inventory:CanAcceptCount(v, 60)
				v = v.components.stackable:Get(num)
			end
			--end

			if v.components.trap and v.components.trap:IsSprung() and v.components.trap:HasLoot() then
				v.components.trap:Harvest(caster)
			else
				caster.components.inventory:GiveItem(v, nil, v:GetPosition())
			end
		end
	end

	if caster.components.sanity ~= nil then
		caster.components.sanity:DoDelta(-TUNING.SANITY_LARGER)
	end
	staff.components.finiteuses:Use(1)
end
---------Can Cast Fn---------
-- local function can_cast_fn(doer, target, pos)
--	 return target and target.components.inventoryitem or target:HasTag("player")
-- end

---------COMMON FUNCTIONS---------
-- Vanilla prefabs/staff_lunarplant.lua:SetFxOwner (765779): copied, local there; the fx draws the held and floating staff over an empty swap symbol
local function SetFxOwner(inst, owner)
	if inst._fxowner ~= nil and inst._fxowner.components.colouradder ~= nil then
		inst._fxowner.components.colouradder:DetachChild(inst.fx)
	end
	inst._fxowner = owner
	if owner ~= nil then
		inst.fx.entity:SetParent(owner.entity)
		inst.fx.Follower:FollowSymbol(owner.GUID, "swap_object", nil, nil, nil, true)
		inst.fx.components.highlightchild:SetOwner(owner)
		if owner.components.colouradder ~= nil then
			owner.components.colouradder:AttachChild(inst.fx)
		end
	else
		inst.fx.entity:SetParent(inst.entity)
		inst.fx.Follower:FollowSymbol(inst.GUID, "swap_spear", nil, nil, nil, true)
		inst.fx.components.highlightchild:SetOwner(inst)
	end
end

local function PushIdleLoop(inst)
	inst.AnimState:PushAnimation("idle")
end

-- Vanilla components/floater.lua:Floater:SwitchToDefaultAnim (765779): plays the idle anim once after floating
local function OnStopFloating(inst)
	inst.fx.AnimState:SetFrame(0)
	inst:DoTaskInTime(0, PushIdleLoop)
end

local function onequip(inst, owner)
	owner.AnimState:OverrideSymbol("swap_object", "blackholestaff", "swap_blackholestaff")
	owner.AnimState:Show("ARM_carry")
	owner.AnimState:Hide("ARM_normal")
	SetFxOwner(inst, owner)
end

local function onunequip(inst, owner)
	owner.AnimState:Hide("ARM_carry")
	owner.AnimState:Show("ARM_normal")
	SetFxOwner(inst, nil)
end

local function SetupFxAnim(inst)
	inst.AnimState:SetSymbolBloom("blackhole")
	inst.AnimState:SetSymbolLightOverride("blackhole", 0.5)
end

local function onunequip_skinned(inst, owner)
	if inst:GetSkinBuild() ~= nil then
		owner:PushEvent("unequipskinneditem", inst:GetSkinName())
	end

	onunequip(inst, owner)
end

---------- SPECIFIC FUNC ----------
local function blackhole()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddSoundEmitter()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("blackholestaff")
	inst.AnimState:SetBuild("blackholestaff")
	inst.AnimState:PlayAnimation("idle", true)
	SetupFxAnim(inst)

	inst:AddTag("nopunch")
	inst:AddTag("allow_action_on_impassable")

	local swap_data = { sym_build = "blackholestaff", sym_name = "swap_blackholestaff" }
	MakeInventoryFloatable(inst, "med", 0.1, { 0.9, 0.4, 0.9 }, true, -13, swap_data)

	-- inst.drawatlasoverride = "images/inventoryimages/blackholestaff.xml"
	-- inst.drawimageoverride = "blackholestaff"

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	local frame = math.random(inst.AnimState:GetCurrentAnimationNumFrames()) - 1
	inst.AnimState:SetFrame(frame)
	inst.fx = SpawnPrefab("blackholestaff_fx")
	inst.fx.AnimState:SetFrame(frame)
	SetFxOwner(inst, nil)
	inst:ListenForEvent("floater_stopfloating", OnStopFloating)

	inst:AddComponent("finiteuses")
	inst.components.finiteuses:SetOnFinished(function(inst)
		inst.SoundEmitter:PlaySound("dontstarve/common/gem_shatter")
		inst:Remove()
	end)

	inst:AddComponent("inspectable")

	inst:AddComponent("inventoryitem")
	-- inst.components.inventoryitem.imagename = "blackholestaff"
	-- inst.components.inventoryitem.atlasname = resolvefilepath("images/inventoryimages/blackholestaff.xml")

	inst:AddComponent("tradable")

	inst:AddComponent("equippable")
	inst.components.equippable:SetOnEquip(onequip)

	inst.components.equippable:SetOnUnequip(onunequip)

	inst.fxcolour = { 1 / 255, 1 / 255, 1 / 255 }

	-- inst.spellfn = pickup
	inst:AddComponent("spellcaster")
	inst.components.spellcaster.canuseonpoint = true
	inst.components.spellcaster.canuseonpoint_water = true
	inst.components.spellcaster.canuseontargets = false
	inst.components.spellcaster.canusefrominventory = true
	inst.components.spellcaster:SetSpellFn(pickup)
	-- inst.components.spellcaster:SetCanCastFn(can_cast_fn)

	inst.components.finiteuses:SetMaxUses(TUNING.BLACKHOLESTAFF_USES)
	inst.components.finiteuses:SetUses(TUNING.BLACKHOLESTAFF_USES)

	MakeHauntableLaunch(inst)

	return inst
end

local function fx()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddFollower()
	inst.entity:AddNetwork()

	inst:AddTag("FX")

	inst.AnimState:SetBank("blackholestaff")
	inst.AnimState:SetBuild("blackholestaff")
	inst.AnimState:PlayAnimation("swap_loop", true)
	SetupFxAnim(inst)

	inst:AddComponent("highlightchild")

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("colouradder")

	inst.persists = false

	return inst
end

-- return Prefab("blackholestaff", blackhole, assets, prefabs.blackhole),
--	 Prefab("nightmarestaff", nightmare, assets, prefabs.nightmare)
return Prefab("blackholestaff", blackhole, assets, prefabs.blackhole), Prefab("blackholestaff_fx", fx, assets)
