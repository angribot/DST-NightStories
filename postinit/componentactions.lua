local ACTIONS = GLOBAL.ACTIONS

local UpvalueUtil = require("glassicapi/upvalue")

local DUMMY_NOT_HAUNTABLE_TAGS = { "playerghost", "reviving", "haunted", "catchable" }

local COMPONENT_ACTIONS = devassert(UpvalueUtil.GetUpvalue(GLOBAL.EntityScript.CollectActions, "COMPONENT_ACTIONS"), "Could not find COMPONENT_ACTIONS")
if COMPONENT_ACTIONS then
	local SCENE = COMPONENT_ACTIONS.SCENE
	local scene_hauntable = SCENE.hauntable
	function SCENE.hauntable(inst, doer, actions, ...)
		if inst:HasTag("nightmare_twins") then
			if doer.prefab == "dummy" and not inst:HasAnyTag(DUMMY_NOT_HAUNTABLE_TAGS) then
				table.insert(actions, ACTIONS.HAUNT)
			end
		else
			scene_hauntable(inst, doer, actions, ...)
		end
	end
end
