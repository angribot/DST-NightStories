local UpvalueUtil = require("glassicapi/upvalue")

local function is_only_crystal_insanity(player)
	local sources = player.components.sanity.inducedinsanity_sources
	return sources and sources.civi_crystals and GLOBAL.GetTableSize(sources) == 1
end

local function cap_population(params)
	params.targetpop = math.min(params.targetpop, #params.ents)
end

AddComponentPostInit("shadowcreaturespawner", function(self)
	local population_path = "Start.UpdatePopulation"
	local spawn_path = "StartSpawn.UpdateSpawn"
	for _, listener in ipairs(self.inst.event_listeners.ms_playerjoined[self.inst]) do
		local update_population = UpvalueUtil.GetUpvalue(listener, population_path)
		local update_spawn = update_population and UpvalueUtil.GetUpvalue(update_population, spawn_path)
		if update_spawn then
			UpvalueUtil.SetUpvalue(update_population, spawn_path, function(player, params)
				if is_only_crystal_insanity(player) then
					cap_population(params)
				end
				return update_spawn(player, params)
			end)
			UpvalueUtil.SetUpvalue(listener, population_path, function(player, params)
				if not is_only_crystal_insanity(player) then
					return update_population(player, params)
				end
				-- Vanilla components/sanity.lua:oninducedinsanity (768999): assigning the property writes the derived sanity to the replica
				local induced = player.components.sanity._.inducedinsanity
				local value = induced[1]
				induced[1] = nil
				update_population(player, params)
				induced[1] = value
				cap_population(params)
			end)
			return
		end
	end
	devassert(false, "Could not find UpdatePopulation or UpdateSpawn")
end)
