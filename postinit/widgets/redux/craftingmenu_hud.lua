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
	if self.owner.prefab == "dummy" then
		-- Vanilla widgets/redux/craftingmenu_hud.lua:UpdateRecipesForHealthIngredients (770015): groups exact costs with higher values
		-- Vanilla components/builder.lua:Builder:HasCharacterIngredient (770015): health must exceed the cost, not just match it
		local last_segment
		self.inst:ListenForEvent("healthdelta", function(owner)
			local segment = math.ceil(owner.replica.health:GetCurrent() / GLOBAL.CHARACTER_INGREDIENT_SEG)
			if segment ~= last_segment then
				last_segment = segment
				self:UpdateRecipes()
			end
		end, self.owner)
	end
	self:RebuildRecipes()
end)
