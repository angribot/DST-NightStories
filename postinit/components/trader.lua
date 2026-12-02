GLOBAL.setfenv(1, GLOBAL)

local function GivesGoldOrCandy(item)
	local tradable = item.components.tradable
	return tradable ~= nil and (tradable.goldvalue > 0 or (tradable.halloweencandyvalue or 0) > 0)
end

local function IsBirdFood(item)
	local edible = item.components.edible
	return edible ~= nil and (edible.foodtype ~= FOODTYPE.LUNAR_SHARDS or item.prefab == "moonglass_charged")
end

local function Always()
	return true
end

local WHOLE_STACK_TESTS = {
	pigking = GivesGoldOrCandy,
	birdcage = IsBirdFood,
	antlion = Always,
}

local Trader = require("components/trader")
local AcceptGift = Trader.AcceptGift
function Trader:AcceptGift(giver, item, count)
	local test = WHOLE_STACK_TESTS[self.inst.prefab]
	if test ~= nil and item.components.stackable ~= nil and test(item) then
		count = item.components.stackable.stacksize
	end
	return AcceptGift(self, giver, item, count)
end
