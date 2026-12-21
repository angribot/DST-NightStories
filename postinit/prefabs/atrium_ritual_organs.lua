local AddPrefabPostInit = AddPrefabPostInit
GLOBAL.setfenv(1, GLOBAL)

for _, name in ipairs({ "rocky", "bat", "worm" }) do
	AddPrefabPostInit("atrium_ritual_organ_" .. name, function(inst)
		-- Vanilla prefabs/atrium_ritual_organs.lua:MakeRitualOrgan (768736): creates the organs without a SoundEmitter
		inst.entity:AddSoundEmitter()
	end)
end
