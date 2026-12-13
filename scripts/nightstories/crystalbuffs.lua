local positive = {
	buff_attack = true,
	buff_playerabsorption = true,
	buff_workeffectiveness = true,
	buff_moistureimmunity = true,
	buff_electricattack = true,
	buff_sleepresistance = true,
	buff_sleepimmunity = true,
	buff_glash = true,
	buff_shadowglash = true,
	buff_friendshiptotem_dark = true,
	buff_friendshiptotem_light = true,
	healthregenbuff = true,
	sweettea_buff = true,
	tillweedsalve_buff = true,
	compostheal_buff = true,
	wintersfeastbuff = true,
	nonslipgrit_buff = true,
	wortox_soulecho_buff = true,
}

local function Scale(buff, mult)
	local name = buff.prefab
	if not (positive[name] or name:match("^hermitcrabtea_.*_buff$") or name:match("^halloweenpotion_.*_buff$")) then
		return
	end
	local timer = buff.components.timer
	local key = timer:TimerExists("buffover") and "buffover" or "regenover"
	local entry = timer.timers[key]
	if entry and (entry.crystalmult or 1) ~= mult then
		local ratio = mult / (entry.crystalmult or 1)
		timer:SetTimeLeft(key, timer:GetTimeLeft(key) * ratio)
		entry.initial_time = entry.initial_time * ratio
		entry.crystalmult = mult
	end
end

local function Install(inst)
	local buffs = inst.components.debuffable
	local add = buffs.AddDebuff
	function buffs:AddDebuff(...)
		local buff = add(self, ...)
		if buff then
			Scale(buff, inst.buff_duration_mult)
		end
		return buff
	end
	local save, load = buffs.OnSave, buffs.OnLoad
	function buffs:OnSave()
		local data = save(self)
		if data then
			data.crystalmult = inst.buff_duration_mult
		end
		return data
	end
	function buffs:OnLoad(data)
		load(self, data)
		for _, v in pairs(self.debuffs) do
			local timer = v.inst.components.timer
			if timer and data.crystalmult then
				local entry = timer.timers.buffover or timer.timers.regenover
				if entry then
					entry.crystalmult = data.crystalmult
				end
			end
			Scale(v.inst, inst.buff_duration_mult)
		end
	end
end

return { Install = Install, Scale = Scale }
