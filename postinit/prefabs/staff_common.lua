-- Vanilla prefabs/king_cane.lua:SetGem (762172): calls fns.orange again on every gem change
local stafffns = require("prefabs/staff_common").fns
local orange = stafffns.orange
stafffns.orange = function(inst, ...)
	orange(inst, ...)

	local blinkstaff = inst.components.blinkstaff
	local onblink = blinkstaff.onblinkfn
	-- Vanilla mainfunctions.lua:SpawnPrefabFromSim (762172): sets inst.prefab only after the constructor returns
	blinkstaff.onblinkfn = function(staff, pos, caster)
		-- Vanilla prefabs/staff_common.lua:onblink (762172): uses caster only for the sanity cost
		if caster ~= nil then
			-- Vanilla actions.lua:ACTIONS_MAP_REMAP[ACTIONS.BLINK.code] (768513): caps distancecount at 20, exactly the uses from zero to full corruption
			-- Too Strong Fixed main/modules/blink_map.lua:BlinkKingCaneOnMap (f7e8269): repeats onblinkfn for each uncorrupted use but calls Blink once
			if staff.prefab == "king_cane" then
				if staff:AbsorbCorruption(caster) then
					caster = nil
				end
			elseif caster.CanShadowpoof ~= nil and caster:CanShadowpoof(staff) then
				if caster:PayShadowpoof(staff) then
					return
				end
				caster = nil
			end
		end
		return onblink(staff, pos, caster)
	end

	local spawn_effect = blinkstaff.SpawnEffect
	local shadowpoof
	function blinkstaff:SpawnEffect(caster)
		-- Vanilla components/blinkstaff.lua:BlinkStaff:Blink (770015): spawns the first effect after cancelling the old task and before scheduling OnBlinked
		-- Vanilla scheduler.lua:Scheduler:OnTick (770015): clears the task time only after the callback returns
		if GLOBAL.GetTaskTime(self.blinktask) == -1 then
			shadowpoof = self.frontfx == "sand_puff_large_front" and self.backfx == "sand_puff_large_back" and caster.CanShadowpoof ~= nil and caster:CanShadowpoof(inst)
		end
		if not shadowpoof then
			return spawn_effect(self, caster)
		end

		local front, back = self.frontfx, self.backfx
		self:SetFX("shadow_puff_large_front", "shadow_puff_large_back")
		spawn_effect(self, caster)
		self:SetFX(front, back)
	end
end
