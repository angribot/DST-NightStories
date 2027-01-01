local UpvalueUtil = require("glassicapi/upvalue")

local function GetStackSize(item)
	return item.components.stackable and item.components.stackable:StackSize() or 1
end

local function GetBird(inst)
	return inst.components.occupiable and inst.components.occupiable:GetOccupant() or nil
end

local function IsBrillianceFeed(bird, item)
	return bird ~= nil and bird:HasTag("bird_mutant_rift") and item.prefab == "moonglass_charged"
end

local function SpawnLoot(inst, prefab, count)
	for _ = 1, count do
		inst.components.lootdropper:SpawnLootPrefab(prefab)
	end
end

local digest_food

-- Vanilla prefabs/birdcage.lua:DigestFood (765779): digests one item and drops at most one Pure Brilliance per cooldown
local function DigestFood(inst, food, giver)
	local bird = GetBird(inst)
	local eaten = bird ~= nil and bird._stash_infused_eaten or nil
	if eaten ~= nil and bird.do_drop_brilliance and IsBrillianceFeed(bird, food) then
		bird._stash_infused_eaten = nil
		local count = TUNING.RIFT_BIRD_EAT_COUNT_FOR_BRILLIANCE
		SpawnLoot(inst, "purebrilliance", math.floor(eaten / count) - 1)
		SpawnLoot(inst, "moonglass_charged", eaten % count)
		return digest_food(inst, food, giver)
	end
	for _ = 1, GetStackSize(food) do
		digest_food(inst, food, giver)
	end
end

local function WrapOnAccept(onaccept)
	return function(inst, giver, item, ...)
		local bird = GetBird(inst)
		if not IsBrillianceFeed(bird, item) then
			return onaccept(inst, giver, item, ...)
		end
		-- Vanilla prefabs/birdcage.lua:OnGetItem (765779): counts one Infused Moon Shard and starts the cooldown at the threshold
		local eaten = bird._infused_eaten + GetStackSize(item)
		bird._infused_eaten = eaten - 1
		onaccept(inst, giver, item, ...)
		if bird.do_drop_brilliance then
			bird._stash_infused_eaten = eaten
		end
	end
end

AddPrefabPostInit("birdcage", function(inst)
	if not GLOBAL.TheWorld.ismastersim then
		return
	end

	local trader = inst.components.trader
	local AcceptGift = trader.AcceptGift
	function trader:AcceptGift(giver, item, count)
		local edible = item.components.edible
		if item.components.stackable and edible and (edible.foodtype ~= GLOBAL.FOODTYPE.LUNAR_SHARDS or item.prefab == "moonglass_charged") then
			count = item.components.stackable.stacksize
		end
		return AcceptGift(self, giver, item, count)
	end

	if digest_food == nil then
		digest_food = devassert(UpvalueUtil.GetUpvalue(trader.onaccept, "DigestFood"), "Could not find DigestFood")
		if digest_food == nil then
			return
		end
		UpvalueUtil.SetUpvalue(trader.onaccept, "DigestFood", DigestFood)
	end
	trader.onaccept = WrapOnAccept(trader.onaccept)
end)
