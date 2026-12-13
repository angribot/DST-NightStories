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

local function Scale(buff, mult, previous)
	local name = buff.prefab
	if not (positive[name] or name:match("^hermitcrabtea_.*_buff$") or name:match("^halloweenpotion_.*_buff$")) then
		return
	end
	local timer = buff.components.timer
	local key = timer:TimerExists("buffover") and "buffover" or "regenover"
	local left = timer:GetTimeLeft(key)
	local old = previous or buff.crystalmult or 1
	if left and old ~= mult then
		local ratio = mult / old
		local initial = left + timer:GetTimeElapsed(key)
		local paused = timer:IsPaused(key)
		timer:StopTimer(key)
		timer:StartTimer(key, math.max(0, left * ratio), paused, initial * ratio)
	end
	if name == "wintersfeastbuff" and not buff.crystalmult then
		local bonus = buff.addeffectbonusfn
		function buff:addeffectbonusfn(...)
			local factor = self.crystalmult
			Scale(self, 1)
			bonus(self, ...)
			Scale(self, factor)
		end
	end
	buff.crystalmult = mult
end

local function Install(inst)
	local buffs = inst.components.debuffable
	local add = buffs.AddDebuff
	function buffs:AddDebuff(name, ...)
		local current = self:GetDebuff(name)
		if current then
			Scale(current, 1)
		end
		local buff = add(self, name, ...)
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
			Scale(v.inst, inst.buff_duration_mult, data.crystalmult)
		end
	end
end

return { Install = Install, Scale = Scale }
