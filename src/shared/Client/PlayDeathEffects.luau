local Network = require("@Network/Network")
local Client = require("@Core/Simulation/Client")
local Ragdoll = require("@Shared/Effects/Ragdoll")
local AssetManager = require("@Shared/Assets/AssetManager")

local deathEffectEvent = Network.Event("DeathEffect")

type Ragdoll = Ragdoll.Ragdoll

type DeathEffectParams = {
	Type: string,
	EntityId: number,
	Params: {
		Velocity: Vector3,
	},
}

--[[
    DecapitatedRagdollStiff = function(ragdoll, args)
		ragdoll:DetachLimb("Head")
	end,
	
	DecapitatedRagdoll = function(ragdoll, args)
		ragdoll:ApplyImpulse(args.Args.Velocity)
		ragdoll:DetachLimb("Head")
		ragdoll:ApplyImpulseToLimb("Head", args.Args.Velocity)
	end,
	
	DecapitatedRagdollStiffBody = function(ragdoll, args)
		ragdoll:DetachLimb("Head")
		ragdoll:ApplyImpulseToLimb("Head", args.Args.Velocity)
	end,
]]

deathEffectEvent:Connect(function(params: DeathEffectParams)
	local entity = Client.NetworkedEntities[params.EntityId]

	local worldModel = entity.WorldModel
	if not worldModel then
		return
	end

	local cFrame = worldModel:GetPivot()
	worldModel.Archivable = true -- Just in case?

	local ragdoll = Ragdoll.new(worldModel)

	local deathEffect = params.Type

	ragdoll:PivotTo(cFrame)

	if deathEffect == "RagdollStiff" then -- Flop over
		ragdoll:Stage()
	elseif deathEffect == "DecapitatedRagdollStiff" then
		ragdoll:Stage()
		ragdoll:DetachLimb("Head")
	elseif deathEffect == "DecapitatedRagdoll" then
		ragdoll:Stage()
		ragdoll:DetachLimb("Head")
		ragdoll:ApplyImpulseToLimb("Head", params.Params.Velocity)
		ragdoll:ApplyImpulse(params.Params.Velocity)
	elseif deathEffect == "DecapitatedRagdollStiffBody" then
		ragdoll:Stage()
		ragdoll:DetachLimb("Head")
		ragdoll:ApplyImpulseToLimb("Head", params.Params.Velocity)
	elseif deathEffect == "BreakJoints" then
		ragdoll:Stage()
		ragdoll:Gib()
	elseif deathEffect == "Gib" then
		ragdoll:Stage()
		ragdoll:Gib(params.Params.Velocity)
	elseif deathEffect == "Headshot" then
		local animation = AssetManager.GetAnimation("ragdoll_deaths/headshot")
		ragdoll:PlayAnimation(animation, function(self: Ragdoll, track: AnimationTrack)
			self:Stage()
		end)
	else -- Default to normal ragdoll
		ragdoll:Stage()
		ragdoll:ApplyImpulse(params.Params.Velocity)
	end
end)

return nil
