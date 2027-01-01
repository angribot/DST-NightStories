local Utils = require("nightstories/utils")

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
	if inst.components.finiteuses:GetUses() > 0 then
		inst.AnimState:PushAnimation("idle")
	end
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

local GLOW_SYMBOLS = { "horizon", "silkfire", "ember", "cinder" }
local function SetupFxAnim(inst)
	for _, symbol in ipairs(GLOW_SYMBOLS) do
		inst.AnimState:SetSymbolBloom(symbol)
		inst.AnimState:SetSymbolLightOverride(symbol, 0.5)
	end
	inst.AnimState:SetSymbolLightOverride("halo", 0.25)
end

local function onunequip_skinned(inst, owner)
	if inst:GetSkinBuild() ~= nil then
		owner:PushEvent("unequipskinneditem", inst:GetSkinName())
	end

	onunequip(inst, owner)
end

local function SetupComponents(inst)
	inst:AddComponent("equippable")
	inst.components.equippable:SetOnEquip(onequip)
	inst.components.equippable:SetOnUnequip(onunequip)

	inst:AddComponent("spellcaster")
	local spellcaster = inst.components.spellcaster
	spellcaster.canuseonpoint = true
	spellcaster.canuseonpoint_water = true
	spellcaster.canuseontargets = true
	spellcaster.canusefrominventory = true
	spellcaster:SetCanCastFn(Utils.CanCastBlackholeStaff)
	spellcaster:SetSpellFn(pickup)
	-- Vanilla componentactions.lua:COMPONENT_ACTIONS (770015): castontargets offers CASTSPELL without checking the custom target filter
	inst:RemoveTag("castontargets")
end

local function DisableComponents(inst)
	inst:RemoveComponent("equippable")
	inst:RemoveComponent("spellcaster")
end

local FLOAT_SCALE_BROKEN = { 0.7, 0.5, 0.7 }
local FLOAT_SCALE = { 0.9, 0.4, 0.9 }

local function OnIsBrokenDirty(inst)
	if inst.isbroken:value() then
		inst.components.floater:SetVerticalOffset(0.15)
		inst.components.floater:SetScale(FLOAT_SCALE_BROKEN)
	else
		inst.components.floater:SetVerticalOffset(0.1)
		inst.components.floater:SetScale(FLOAT_SCALE)
	end
end

local SWAP_DATA_BROKEN = { sym_build = "blackholestaff", sym_name = "swap_blackholestaff_broken_float", bank = "blackholestaff", anim = "broken" }
local SWAP_DATA = { sym_build = "blackholestaff", sym_name = "swap_blackholestaff" }

-- Vanilla prefabs/staff_lunarplant.lua:SetIsBroken (768999): copied, local there; the swap data names the art of this staff
local function SetIsBroken(inst, isbroken)
	if isbroken then
		inst.components.floater:SetBankSwapOnFloat(true, -5, SWAP_DATA_BROKEN)
		if inst.fx ~= nil then
			inst.fx:Hide()
		end
	else
		inst.components.floater:SetBankSwapOnFloat(true, -13, SWAP_DATA)
		if inst.fx ~= nil then
			inst.fx:Show()
		end
	end
	inst.isbroken:set(isbroken)
	OnIsBrokenDirty(inst)
end

-- Vanilla prefabs/staff_lunarplant.lua:OnBroken (768999): copied, local there; it disables the spellcaster instead of the weapon
local function OnBroken(inst)
	if inst.components.equippable ~= nil then
		DisableComponents(inst)
		inst.AnimState:PlayAnimation("broken")
		SetIsBroken(inst, true)
		inst:AddTag("broken")
		inst.components.inspectable.nameoverride = "BROKEN_FORGEDITEM"
	end
end

-- Vanilla prefabs/staff_lunarplant.lua:OnRepaired (768999): copied, local there; it restores the spellcaster instead of the weapon
local function OnRepaired(inst)
	if inst.components.equippable == nil then
		SetupComponents(inst)
		inst.fx.AnimState:SetFrame(0)
		inst.AnimState:PlayAnimation("idle", true)
		SetIsBroken(inst, false)
		inst:RemoveTag("broken")
		inst.components.inspectable.nameoverride = nil
	end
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
	inst:AddTag("show_broken_ui")

	MakeInventoryFloatable(inst, "med")
	inst.isbroken = net_bool(inst.GUID, "blackholestaff.isbroken", "isbrokendirty")
	SetIsBroken(inst, false)

	-- inst.drawatlasoverride = "images/inventoryimages/blackholestaff.xml"
	-- inst.drawimageoverride = "blackholestaff"

	inst.entity:SetPristine()
	if not TheWorld.ismastersim then
		inst:ListenForEvent("isbrokendirty", OnIsBrokenDirty)
		return inst
	end

	local frame = math.random(inst.AnimState:GetCurrentAnimationNumFrames()) - 1
	inst.AnimState:SetFrame(frame)
	inst.fx = SpawnPrefab("blackholestaff_fx")
	inst.fx.AnimState:SetFrame(frame)
	SetFxOwner(inst, nil)
	inst:ListenForEvent("floater_stopfloating", OnStopFloating)

	inst:AddComponent("finiteuses")
	inst.components.finiteuses:SetMaxUses(TUNING.BLACKHOLESTAFF_USES)
	inst.components.finiteuses:SetUses(TUNING.BLACKHOLESTAFF_USES)

	inst:AddComponent("inspectable")

	inst:AddComponent("inventoryitem")
	-- inst.components.inventoryitem.imagename = "blackholestaff"
	-- inst.components.inventoryitem.atlasname = resolvefilepath("images/inventoryimages/blackholestaff.xml")

	inst:AddComponent("tradable")

	SetupComponents(inst)

	inst.fxcolour = { 1 / 255, 1 / 255, 1 / 255 }

	MakeForgeRepairable(inst, FORGEMATERIALS.VOIDCLOTH, OnBroken, OnRepaired)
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
