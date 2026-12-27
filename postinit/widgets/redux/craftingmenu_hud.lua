local SHADOWGLASH = "shadowglash_builder"

AddClassPostConstruct("widgets/redux/craftingmenu_hud", function(self)
	local rebuild_recipes = self.RebuildRecipes
	self.RebuildRecipes = function(self, ...)
		rebuild_recipes(self, ...)
		local data = self.valid_recipes[SHADOWGLASH]
		if data ~= nil then
			data.recipe = GLOBAL.AllRecipes[SHADOWGLASH].ForInventory(self.owner.replica.inventory)
		end
	end

	local function refresh()
		self:UpdateRecipes()
	end
	self.inst:ListenForEvent("equip", refresh, self.owner)
	self.inst:ListenForEvent("unequip", refresh, self.owner)
	self:RebuildRecipes()
end)
