local types = require("@engine/types")

local crunchyroll = require("@pkg/crunchyroll")

type Tick = types.Tick
export type LimbInfo = crunchyroll.LimbInfo
type Rig = crunchyroll.Rig
type Track = crunchyroll.AnimationTrack

export type Pose = {
	transform: CFrame,
	limbs: LimbInfo,
}

local animator = {}
animator.__index = animator

export type Identity = setmetatable<{
	pose_history: { [Tick]: Pose },
	current_pose: Pose,
	rig: Rig,
}, typeof(animator)>

function animator.new()
	local self = {
		pose_history = {},
		current_pose = {},
	}
	setmetatable(self, animator)

	return self
end

function animator.create_rig(limb_info: LimbInfo): Rig
	return crunchyroll.create_rig(limb_info)
end

function animator.update_pose_history(self: Identity, current_tick: Tick) end

return animator
