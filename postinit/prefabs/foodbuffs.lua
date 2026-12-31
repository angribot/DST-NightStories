local function set_duration(inst, duration)
	local timer = inst.components.timer
	timer:StopTimer("buffover")
	timer:StartTimer("buffover", duration)
end

AddPrefabPostInit("buff_moistureimmunity", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end
	local debuff = inst.components.debuff
	local onattached, onextended = debuff.onattachedfn, debuff.onextendedfn

	debuff:SetAttachedFn(function(inst, target, followsymbol, followoffset, duration)
		onattached(inst, target)
		if duration ~= nil then
			set_duration(inst, duration)
		end
	end)

	debuff:SetExtendedFn(function(inst, target, followsymbol, followoffset, duration)
		local left = inst.components.timer:GetTimeLeft("buffover")
		if duration == nil then
			onextended(inst, target)
			duration = TUNING.BUFF_MOISTUREIMMUNITY_DURATION
		end
		set_duration(inst, math.max(left, duration))
	end)
end)
