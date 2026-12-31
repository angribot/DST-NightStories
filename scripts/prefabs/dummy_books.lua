local assets = {
	Asset("ANIM", "anim/dummy_books.zip"),
	Asset("ANIM", "anim/swap_dummy_books.zip"),
}

local prefabs = {
	"splash_ocean",
	"book_fx",
}

local UpvalueUtil = require("glassicapi/upvalue")
local HARVEST_CANT_TAGS = { "INLIMBO" }

local function ToggleDownfall(inst, reader)
	local world = TheWorld
	local components = world.net.components
	local weather = world:HasTag("cave") and components.caveweather or components.weather
	local state = weather:OnSave()
	if state.precipmode ~= "dynamic" or state.preciptype == "lunarhail" then
		return true
	end

	if world.pendingdownfalls then
		world.pendingdownfalls = world.pendingdownfalls + 1
		return true
	end

	local start = state.preciptype == "none"

	local function OnWeatherTick()
		local current = weather:OnSave()
		if current.precipmode == "dynamic" and current.preciptype ~= "lunarhail" and (current.preciptype ~= "none") == start then
			-- Vanilla components/weather.lua:RandomizeMoistureFloor (768999): the minimum seasonal floor is 25% of the ceiling times the season multiplier.
			local target = 0.25 * current.moistureceil * current.moisturefloormultiplier
			local floor = UpvalueUtil.GetUpvalue(weather.OnSave, "_moisturefloor")
			if start then
				floor:set(target)
			elseif current.moisture > target then
				-- Vanilla components/weather.lua:OnDeltaMoisture (768999): moisture cannot drop below the floor.
				floor:set(target)
				world:PushEvent("ms_deltamoisture", -current.moisture)
			end

			if world.pendingdownfalls > 1 then
				world.pendingdownfalls = world.pendingdownfalls - 1
				start = not start
				world:PushEvent("ms_forceprecipitation", start)
				return
			end
		end

		world:RemoveEventCallback("weathertick", OnWeatherTick)
		world.pendingdownfalls = nil
	end

	-- Vanilla components/weather.lua:self:OnUpdate (768999): the new precipitation thresholds are set before weathertick.
	world.pendingdownfalls = 1
	world:ListenForEvent("weathertick", OnWeatherTick)
	world:PushEvent("ms_forceprecipitation", start)
	return true
end

local book_defs = {
	{
		name = "book_toggledownfall",
		uses = TUNING.BOOK_USES_SMALL,
		read_sanity = -TUNING.SANITY_HUGE,
		peruse_sanity = -TUNING.SANITY_HUGE,
		fx = "fx_book_rain",
		fxmount = "fx_book_rain_mount",
		fn = ToggleDownfall,
		perusefn = function(inst, reader)
			if reader.peruse_toggledownfall then
				reader.peruse_toggledownfall(reader)
			end
			reader.components.talker:Say(GetString(reader, "ANNOUNCE_READ_BOOK", "BOOK_TOGGLEDOWNFALL"))
			return true
		end,
	},

	{
		name = "book_harvest",
		uses = TUNING.BOOK_USES_LARGE,
		read_sanity = -TUNING.SANITY_LARGER,
		peruse_sanity = -TUNING.SANITY_HUGE,
		layer_sound = { frame = 30, sound = "wickerbottom_rework/book_spells/upgraded_horticulture" },
		deps = { "saltrock" },
		fn = function(inst, reader)
			local success
			local pos = Vector3(reader.Transform:GetWorldPosition())
			local ents = TheSim:FindEntities(pos.x, pos.y, pos.z, 30, nil, HARVEST_CANT_TAGS)
			local NO_PICK_DEFS = {
				"flower",
				"flower_evil",
				"gemsocket",
			}
			local HARVESTABLE_DEFS = {
				"beebox",
				"waterplant_baby",
				"waterplant",
			}
			local DRYINGRACK_DEFS = {
				"meatrack",
				"meatrack_hermit_multi",
			}
			for k, v in pairs(ents) do
				if v.components.pickable and not table.contains(NO_PICK_DEFS, v.prefab) then
					if v.components.pickable:Pick(reader) then
						success = true
					end
				end

				if v.components.crop then
					if v.components.crop:Harvest(reader) then
						success = true
					end
				end

				if v.components.harvestable and table.contains(HARVESTABLE_DEFS, v.prefab) then
					if v.components.harvestable:Harvest(reader) then
						success = true
					end
				end

				if v.components.dryingrack and table.contains(DRYINGRACK_DEFS, v.prefab) then
					local container = v.components.dryingrack:GetContainer()
					local saltcollector = v.components.dryingracksaltcollector
					for slot = 1, container:GetNumSlots() do
						local item = container:GetItemInSlot(slot)
						if item and item.components.dryable == nil then
							-- Take the slot's salt first, so the Large Drying Rack does not put it back into the emptied slot.
							local saltcount = saltcollector and saltcollector:RemoveSalt(slot)
							item = container:RemoveItemBySlot(slot)
							-- Vanilla components/inventory.lua:Inventory:GiveItem (762172): puts an item back into its open prevcontainer; Container:MoveItemFromAllOfSlot clears it first
							item.prevcontainer = nil
							item.prevslot = nil
							reader.components.inventory:GiveItem(item, nil, v:GetPosition())
							if saltcount then
								local saltrock = SpawnPrefab("saltrock")
								saltrock.components.stackable:SetStackSize(saltcount)
								reader.components.inventory:GiveItem(saltrock, nil, v:GetPosition())
							end
							success = true
						end
					end
				end
			end
			return success, "NOHARVESTABLE"
		end,
		perusefn = function(inst, reader)
			if reader.peruse_harvest then
				reader.peruse_harvest(reader)
			end
			reader.components.talker:Say(GetString(reader, "ANNOUNCE_READ_BOOK", "BOOK_HARVEST"))
			return true
		end,
	},
}

local function MakeBook(def)
	local prefabs
	if def.deps ~= nil then
		prefabs = {}
		for i, v in ipairs(def.deps) do
			table.insert(prefabs, v)
		end
	end
	if def.fx ~= nil then
		prefabs = prefabs or {}
		table.insert(prefabs, def.fx)
	end
	if def.fxmount ~= nil then
		prefabs = prefabs or {}
		table.insert(prefabs, def.fxmount)
	end
	if def.fx_over ~= nil then
		prefabs = prefabs or {}
		local fx_over_prefab = "fx_" .. def.fx_over .. "_over_book"
		table.insert(prefabs, fx_over_prefab)
		table.insert(prefabs, fx_over_prefab .. "_mount")
	end
	if def.fx_under ~= nil then
		prefabs = prefabs or {}
		local fx_under_prefab = "fx_" .. def.fx_under .. "_under_book"
		table.insert(prefabs, fx_under_prefab)
		table.insert(prefabs, fx_under_prefab .. "_mount")
	end

	local function fn()
		local inst = CreateEntity()

		inst.entity:AddTransform()
		inst.entity:AddAnimState()
		inst.entity:AddSoundEmitter()
		inst.entity:AddNetwork()

		MakeInventoryPhysics(inst)

		inst.AnimState:SetBank("dummy_books")
		inst.AnimState:SetBuild("dummy_books")
		inst.AnimState:PlayAnimation(def.name)

		MakeInventoryFloatable(inst, "med", nil, 0.75)

		inst:AddTag("book")
		inst:AddTag("bookcabinet_item")

		inst.entity:SetPristine()

		if not TheWorld.ismastersim then
			return inst
		end

		-----------------------------------

		inst.def = def
		inst.swap_build = "swap_dummy_books"
		inst.swap_prefix = def.name

		inst:AddComponent("inspectable")
		inst:AddComponent("book")
		inst.components.book:SetOnRead(def.fn)
		inst.components.book:SetOnPeruse(def.perusefn)
		inst.components.book:SetReadSanity(def.read_sanity)
		inst.components.book:SetPeruseSanity(def.peruse_sanity)
		inst.components.book:SetFx(def.fx, def.fxmount)

		inst:AddComponent("inventoryitem")

		inst:AddComponent("finiteuses")
		inst.components.finiteuses:SetMaxUses(def.uses)
		inst.components.finiteuses:SetUses(def.uses)
		inst.components.finiteuses:SetOnFinished(inst.Remove)

		-- Vanilla components/finiteuses.lua:onfiniteuses (768999): keeps the finiteusesrepairable tag through this component
		inst:AddComponent("repairable")
		inst.components.repairable.noannounce = true

		inst:AddComponent("fuel")
		inst.components.fuel.fuelvalue = TUNING.MED_FUEL

		MakeSmallBurnable(inst, TUNING.MED_BURNTIME)
		MakeSmallPropagator(inst)

		MakeHauntableLaunch(inst)

		-- inst:DoTaskInTime(0, function(inst)
		--	 inst.drawnameoverride = rawget(_G, "EncodeStrCode") and EncodeStrCode({content = "NAMES." .. string.upper(inst.prefab)})
		-- end)
		if rawget(_G, "EncodeDrawNameCode") then
			EncodeDrawNameCode(inst)
		end

		return inst
	end

	return Prefab(def.name, fn, assets, prefabs)
end

local books = {}
for i, v in ipairs(book_defs) do
	table.insert(books, MakeBook(v))
	if v.fx_over ~= nil then
		v.fx_over_prefab = "fx_" .. v.fx_over .. "_over_book"
	end
	if v.fx_under ~= nil then
		v.fx_under_prefab = "fx_" .. v.fx_under .. "_under_book"
	end
end
book_defs = nil

return unpack(books)
