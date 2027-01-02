local Attack = require("nightstories/attackcontext")

-- Vanilla prefabs/bramblefx.lua:OnUpdateThorns (770015): check thorn resistance on each linked recipient, not the owner's ally filter.
local function thorn_hit(frame, member)
	local inventory = member.components.inventory
	if not member:HasTag("bramble_resistant") and not (inventory and inventory:EquipHasTag("bramble_resistant")) then
		member.components.combat:GetAttacked(frame.attacker, frame.damage, nil, nil, GLOBAL.shallowcopy(frame.spdamage))
	end
end

local function on_spikes(inst)
	if GLOBAL.TheWorld.ismastersim then
		local looper = inst.components.updatelooper
		looper.OnUpdate = Attack.Batch(looper.OnUpdate, thorn_hit, {})
	end
end

AddPrefabPostInit("bramblefx_armor", on_spikes)
AddPrefabPostInit("bramblefx_armor_upgrade", on_spikes)
AddPrefabPostInit("bramblefx_trap", on_spikes)
