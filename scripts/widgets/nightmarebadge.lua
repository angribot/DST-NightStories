local Badge = require("widgets/badge")
local Image = require("widgets/image")
local UIAnim = require("widgets/uianim")

local function SetLayer(image, name, state)
	image:SetTexture("images/hud/nightmarebadge.xml", "nightmare_" .. name .. "_" .. state .. ".tex")
	image:SetSize(96, 96)
	image:SetPosition(0, 3.84, 0)
end

local NightmareBadge = Class(Badge, function(self, owner)
	Badge._ctor(self, nil, owner, nil, nil, true, nil, true)
	self.backing:Hide()
	self.anim_bonus:Hide()
	self.circleframe:Hide()
	self.background = self:AddChild(Image())
	self.background:MoveToBack()
	self.pulse:MoveToBack()
	self.face = self.underNumber:AddChild(Image())
	self:Refresh()
	self.inst:ListenForEvent("nightmaredirty", function(_, data)
		if not self.shown then
			return
		end
		self:Refresh(data ~= nil)
		if data and data.pulse == 1 then
			self:PulseGreen()
		elseif data and data.pulse == -1 then
			self:PulseRed()
		end
	end, owner)
end)

-- Vanilla widgets/sanitybadge.lua:SanityBadge:SpawnTransitionFX (765779): hide only frame_circle because the frame layer also carries the crack and spiral.
function NightmareBadge:SpawnTransitionFX(anim)
	if self.parent ~= nil then
		local fx = self.parent:AddChild(UIAnim())
		fx:SetPosition(self:GetPosition())
		fx:SetClickable(false)
		fx.inst:ListenForEvent("animover", function()
			fx:Kill()
		end)
		local state = fx:GetAnimState()
		state:SetBank("status_sanity")
		state:SetBuild("status_sanity")
		state:HideSymbol("frame_circle")
		state:PlayAnimation(anim)
	end
end

function NightmareBadge:Refresh(animate)
	local current = self.owner:GetNightmare()
	local heart = self.owner:HasNightmareHeart()
	local covered = self.owner:IsUnderQueenTorch()
	local capacity = self.owner:GetNightmareCapacity()

	-- Vanilla widgets/badge.lua:Badge:SetPercent (765779): rounding the scaled fraction up displays 29/360 as 30.
	local meter = self.circular_meter:GetAnimState()
	self.percent = current / capacity
	meter:SetPercent("meter", self.percent)
	self.num:SetString(tostring(current))

	local state = covered and "torch" or (current > 0 and "active" or "empty")
	if self.state ~= state or self.heart ~= heart then
		local torch_changed = (self.state == "torch") ~= covered
		if animate and (torch_changed or (heart and not self.heart)) and self:IsVisible() and not IsEntityDeadOrGhost(self.owner) then
			self:SpawnTransitionFX(covered and "transition_lunacy" or "transition_sanity")
		end
		self.state = state
		self.heart = heart
		SetLayer(self.background, "back", state)
		SetLayer(self.face, heart and "horror" or "fuel", state)
		if covered then
			meter:SetMultColour(112 / 255, 147 / 255, 31 / 255, 1)
			meter:SetAddColour(51 / 255, 84 / 255, 224 / 255, 0)
		else
			meter:SetMultColour(121 / 255, 95 / 255, 144 / 255, 1)
			meter:SetAddColour(82 / 255, 32 / 255, 111 / 255, 0)
		end
	end
end

return NightmareBadge
