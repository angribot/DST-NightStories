local AddClassPostConstruct = AddClassPostConstruct
GLOBAL.setfenv(1, GLOBAL)

local Crystals = require("nightstories/crystals")

AddClassPostConstruct("widgets/invslot", function(slot)
	if not slot.owner or slot.owner.prefab ~= "civi" then
		return
	end
	local trade = slot.TradeItem
	function slot:TradeItem(stack_mod)
		local owner = self.owner
		local inv = owner.replica.inventory
		local ownslot = self.container == inv or self.container == inv:GetOverflowContainer()
		if not TheFrontEnd.isprimary or not ownslot or not owner.HUD.controls.crystalpanel:CanEdit() then
			return trade(self, stack_mod)
		end
		local item = self.tile and self.tile.item
		if not item or item ~= self.container:GetItemInSlot(self.num) then
			return
		end
		local id = Crystals.ItemId(item)
		if not id then
			return trade(self, stack_mod)
		end
		if Crystals.EmptySlot(owner, id) then
			Crystals.Send("deposit", self.num, id, owner.crystalsession:value(), self.container.inst, Ents[item.GUID])
		end
	end
end)
