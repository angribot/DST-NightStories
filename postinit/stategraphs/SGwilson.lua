local AddStategraphPostInit = AddStategraphPostInit
GLOBAL.setfenv(1, GLOBAL)

-- Vanilla stategraphs/SGwilson.lua:castspell (765779): frame 8 re-enters an existing stun and onexit interrupts it even when another caster owns it.
AddStategraphPostInit("wilson", function(sg)
	for _, event in ipairs(sg.states.castspell.timeline) do
		if event.time == 8 * FRAMES then
			local control = event.fn
			event.fn = function(inst)
				local mem = inst.sg.statemem
				local target = mem.corruptacttarget
				if target and target.prefab == "worm_boss_dirt" and target.chunk then
					target = target.chunk.head
				end
				if target and target.sg and target.sg.statemem.miobosscorrupt then
					mem.corruptacttarget = nil
					inst:ClearBufferedAction()
					return
				end
				control(inst)
			end
			break
		end
	end
end)
