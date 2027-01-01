local UpvalueUtil = require("glassicapi/upvalue")

local function get_reward(giver, item)
	if giver ~= nil and giver.prefab == "miotan" then
		return "nightmarefuel", 2
		--[[ Removed due to new feature.
	elseif TheWorld.state.isalterawake then
		return TheWorld.state.islunarhailing and item and item.components.tradable.goldvalue > 1 and "moonglass_charged" or "moonglass", 1
	]]
	end
	return "goldnugget"
end

-- Vanilla prefabs/pigking.lua:launchitem (765779): copy for the copied ontradeforgold, which calls it
local function launchitem(item, angle)
	local speed = math.random() * 4 + 2
	angle = (angle + math.random() * 60 - 30) * GLOBAL.DEGREES
	item.Physics:SetVel(speed * math.cos(angle), math.random() * 2 + 8, speed * math.sin(angle))
end

-- Vanilla prefabs/pigking.lua:ontradeforgold (760944): copy that rewards each item of a stack, and Mio in Nightmare Fuel
local function ontradeforitem(inst, item, giver, ...)
	GLOBAL.AwardPlayerAchievement("pigking_trader", giver)

	local x, y, z = inst.Transform:GetWorldPosition()
	y = 4.5

	local angle
	if giver ~= nil and giver:IsValid() then
		angle = 180 - giver:GetAngleToPoint(x, 0, z)
	else
		local down = GLOBAL.TheCamera:GetDownVec()
		angle = math.atan2(down.z, down.x) / GLOBAL.DEGREES
		giver = nil
	end

	-- CHANGED PART --
	local stacksize = item.components.stackable and item.components.stackable.stacksize or 1
	local reward, max_num = get_reward(giver, item)
	local amount = max_num and math.min(max_num, item.components.tradable.goldvalue) or item.components.tradable.goldvalue
	for k = 1, amount * stacksize do
		local nug = GLOBAL.SpawnPrefab(reward)
		nug.Transform:SetPosition(x, y, z)
		launchitem(nug, angle)
	end

	if item.components.tradable.tradefor ~= nil then
		for _, v in pairs(item.components.tradable.tradefor) do
			for k = 1, stacksize do
				local item = GLOBAL.SpawnPrefab(v)
				if item ~= nil then
					item.Transform:SetPosition(x, y, z)
					launchitem(item, angle)
				end
			end
		end
	end

	if GLOBAL.IsSpecialEventActive(GLOBAL.SPECIAL_EVENTS.HALLOWED_NIGHTS) then
		for k = 1, stacksize do
			-- pick out up to 3 types of candies to throw out
			local candytypes = { math.random(GLOBAL.NUM_HALLOWEENCANDY), math.random(GLOBAL.NUM_HALLOWEENCANDY), math.random(GLOBAL.NUM_HALLOWEENCANDY) }
			local numcandies = (item.components.tradable.halloweencandyvalue or 1) + math.random(2) + 2

			-- only people in costumes get a good amount of candy!
			if giver ~= nil and giver.components.skinner ~= nil then
				for _, item in pairs(giver.components.skinner:GetClothing()) do
					if GLOBAL.DoesItemHaveTag(item, "COSTUME") or GLOBAL.DoesItemHaveTag(item, "HALLOWED") then
						numcandies = numcandies + math.random(4) + 2
						break
					end
				end
			end

			local numbombs = math.floor(numcandies % 8)

			for k = 1, numcandies do
				local candy = GLOBAL.SpawnPrefab("halloweencandy_" .. GLOBAL.GetRandomItem(candytypes))
				candy.Transform:SetPosition(x, y, z)
				launchitem(candy, angle)
			end

			if numbombs > 0 and GLOBAL.TryLuckRoll(giver, TUNING.PUMPKIN_BOMB_PIGKING_TRADE_CHANCE, GLOBAL.LuckFormulas.LootDropperChance) then
				for k = 1, numbombs do
					local bomb = GLOBAL.SpawnPrefab("pumpkin_bomb")
					bomb.Transform:SetPosition(x, y, z)
					launchitem(bomb, angle)
				end
			end

			if GLOBAL.TryLuckRoll(giver, TUNING.HALLOWEEN_PUMPKINCARVER_PIGKING_TRADE_CHANCE, GLOBAL.LuckFormulas.LootDropperChance) then
				local pumpkincarver = GLOBAL.SpawnPrefab("pumpkincarver" .. math.random(GLOBAL.NUM_HALLOWEEN_PUMPKINCARVERS))
				pumpkincarver.Transform:SetPosition(x, y, z)
				launchitem(pumpkincarver, angle)
			end
		end
	end
	-- end --
end

AddPrefabPostInit("pigking", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	local trader = inst.components.trader
	local AcceptGift = trader.AcceptGift
	function trader:AcceptGift(giver, item, count)
		local tradable = item.components.tradable
		if item.components.stackable and tradable and (tradable.goldvalue > 0 or (tradable.halloweencandyvalue or 0) > 0) then
			count = item.components.stackable.stacksize
		end
		return AcceptGift(self, giver, item, count)
	end

	local onaccept = trader.onaccept
	if devassert(UpvalueUtil.GetUpvalue(onaccept, "ontradeforgold"), "Could not find ontradeforgold") then
		UpvalueUtil.SetUpvalue(onaccept, "ontradeforgold", ontradeforitem)
	end
end)
