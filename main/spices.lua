local NS_SPICES = {
	SPICE_CACTUS = {},
	SPICE_MOONGLASS = {
		oneatenfn = function(_inst, eater)
			eater:AddDebuff("buff_glash", "buff_glash")
		end,
	},
}

require("cooking")
local spicedfoods = require("spicedfoods")
local UpvalueUtil = require("glassicapi/upvalue")

local GenerateSpicedFoods = GLOBAL.GenerateSpicedFoods
local SPICES = devassert(UpvalueUtil.GetUpvalue(GenerateSpicedFoods, "SPICES"), "Could not find SPICES")
if not SPICES then
	return
end

local foods = require("preparedfoods")
local warlyfoods = require("preparedfoods_warly")
-- Vanilla spicedfoods.lua:GenerateSpicedFoods (770015): replaces the recipe for every spice, including ones already registered with the cooker
UpvalueUtil.SetUpvalue(GenerateSpicedFoods, "SPICES", NS_SPICES)
local ok, err = GLOBAL.pcall(function()
	GenerateSpicedFoods(foods)
	GenerateSpicedFoods(warlyfoods)
end)
UpvalueUtil.SetUpvalue(GenerateSpicedFoods, "SPICES", SPICES)
if not ok then
	GLOBAL.error(err, 0)
end
GLOBAL.shallowcopy(NS_SPICES, SPICES)

for _, recipe in pairs(spicedfoods) do
	if NS_SPICES[recipe.spice] ~= nil then
		GLOBAL.AddCookerRecipe("portablespicer", recipe)
	end
end

------------------------------------------------

local AnimState = GLOBAL.AnimState
local anim_state_override_symbol = AnimState.OverrideSymbol
function AnimState:OverrideSymbol(symbol, override_build, override_symbol, ...)
	if symbol == "swap_garnish" and override_build == "spices" and NS_SPICES[override_symbol:upper()] then
		override_build = "ns_spices"
	end
	return anim_state_override_symbol(self, symbol, override_build, override_symbol, ...)
end
