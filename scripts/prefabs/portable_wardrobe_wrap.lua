local assets = {
	Asset("ANIM", "anim/portable_wardrobe_wrap.zip"),
}

local function Consume(inst)
	if inst.components.stackable:IsStack() then
		inst.components.stackable:Get():Remove()
	else
		inst:Remove()
	end
end

local function fn()
	local inst = CreateEntity()

	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()

	MakeInventoryPhysics(inst)

	inst.AnimState:SetBank("portable_wardrobe_wrap")
	inst.AnimState:SetBuild("portable_wardrobe_wrap")
	inst.AnimState:PlayAnimation("idle")

	inst.entity:SetPristine()

	if not TheWorld.ismastersim then
		return inst
	end

	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem:SetSinks(true)

	inst:AddComponent("inspectable")

	MakeSmallBurnable(inst)
	MakeSmallPropagator(inst)

	inst:AddComponent("wardrobe")
	inst.components.wardrobe:SetCanBeShared(true)
	local ApplySkins = inst.components.wardrobe.ApplySkins
	inst.components.wardrobe.ApplySkins = function(...)
		inst:Consume()
		return ApplySkins(...)
	end

	inst:AddComponent("stackable")
	inst.components.stackable.maxsize = TUNING.STACK_SIZE_LARGEITEM

	inst.Consume = Consume

	return inst
end

return Prefab("portable_wardrobe_wrap", fn, assets)
