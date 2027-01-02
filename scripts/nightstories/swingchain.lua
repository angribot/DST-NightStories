-- Vanilla stategraphs/SGwilson.lua:attack (768999): plays the whip animations, which stretch the lash and with it the links of the chain
local function swing_chain(state, anim)
	local onenter = state.onenter
	state.onenter = function(inst, ...)
		onenter(inst, ...)
		if inst.sg.statemem.iswhip and inst.replica.inventory:GetEquippedItem(EQUIPSLOTS.HANDS).prefab == "horrorchain" then
			inst.AnimState:PlayAnimation("horrorchain_pre")
			inst.AnimState:PushAnimation(anim, false)
		end
	end
end

return swing_chain
