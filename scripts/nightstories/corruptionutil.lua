-- Vanilla prefabs/king_cane.lua:OnCorruptedFn (768736): casts the corrupted King's Staff sound with corrupted = 0.5
local CORRUPTED_CAST_SOUND_PARAMS = { corrupted = 0.5 }
-- Vanilla prefabs/shadowheart_infused.lua:OnDroppedAsLoot (768736): stuns a Possessed Shadow Atrium the Ancient Fuelweaver drops for 10±1 seconds
local POSSESSED_STUN_TIME, POSSESSED_STUN_VARIANCE = 10, 1

local function PlayCorruptionFx(inst)
	-- Vanilla prefabs/staff_common.lua:teleport_start (768736): marks a King's Staff teleport with atrium_portal_fx instead of lightning
	SpawnPrefab("atrium_portal_fx").Transform:SetPosition(inst.Transform:GetWorldPosition())
	inst.SoundEmitter:PlaySoundWithParams("dontstarve/wilson/use_kingcane", CORRUPTED_CAST_SOUND_PARAMS)
end

local function CorruptInto(item, prefab)
	local container = item.components.inventoryitem:GetContainer()
	local replacement = SpawnPrefab(prefab)
	if container then
		local slot = container:GetItemSlot(item)
		item:Remove()
		container:GiveItem(replacement, slot)
		return replacement
	end

	replacement.Transform:SetPosition(item.Transform:GetWorldPosition())
	PlayCorruptionFx(replacement)
	item:Remove()
	replacement.components.inventoryitem:SetLanded(false, true)
	return replacement
end

local function PossessShadowHeart(heart)
	local possessed = CorruptInto(heart, "shadowheart_infused")
	if not possessed.components.inventoryitem:IsHeld() then
		possessed.sg:GoToState("stunned", GetRandomWithVariance(POSSESSED_STUN_TIME, POSSESSED_STUN_VARIANCE))
	end
	return true
end

return {
	PlayCorruptionFx = PlayCorruptionFx,
	CorruptInto = CorruptInto,
	PossessShadowHeart = PossessShadowHeart,
}
