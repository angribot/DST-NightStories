modimport("postinit/widgets/inventorybar")
local AddClassPostConstruct = AddClassPostConstruct
GLOBAL.setfenv(1, GLOBAL)
AddClassPostConstruct("widgets/controls", function(controls)
	local owner = controls.owner
	if owner.prefab == "civi" then
		local Panel = require("widgets/crystalpanel")
		controls.crystalpanel = controls.right_root:AddChild(Panel(owner))
	end
end)
