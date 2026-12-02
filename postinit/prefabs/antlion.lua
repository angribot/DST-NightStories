local AddPrefabPostInit = AddPrefabPostInit
GLOBAL.setfenv(1, GLOBAL)

AddPrefabPostInit("antlion", function(inst)
	if not TheWorld.ismastersim then
		return
	end

	local on_given_item = inst.components.trader.onaccept
	inst.components.trader.onaccept = function(inst, giver, item, ...)
		local stacksize = item.components.stackable and item.components.stackable.stacksize or 1
		local tradable = item.components.tradable
		if item.prefab == "antliontrinket" or item.prefab == "cotl_trinket" or tradable.goldvalue > 0 then
			inst.itemstacksize = stacksize
		end
		-- Vanilla prefabs/antlion.lua:OnGivenItem (765779): calms the rage by one item's rocktribute
		local rocktribute = tradable.rocktribute
		tradable.rocktribute = rocktribute * stacksize
		on_given_item(inst, giver, item, ...)
		tradable.rocktribute = rocktribute
	end

	local give_reward = inst.GiveReward
	inst.GiveReward = function(inst)
		local pendingrewarditem = inst.pendingrewarditem
		local tributer = inst.tributer
		if pendingrewarditem and inst.itemstacksize then
			for k = 1, inst.itemstacksize do
				inst.pendingrewarditem = pendingrewarditem
				inst.tributer = tributer
				give_reward(inst)
			end
			inst.itemstacksize = nil
		else
			give_reward(inst)
		end
	end
end)
