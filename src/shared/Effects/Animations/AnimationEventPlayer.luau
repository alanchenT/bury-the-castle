local Types = require("@Types")

local AssetManager = require("@Shared/Assets/AssetManager")

type AnimationEventListener = {
	Rig: Types.AnimatingRig,
	TrackMarkerConnections: { [AnimationTrack]: { RBXScriptConnection } },
}

local listeners: { [Types.AnimatingRig]: AnimationEventListener } = {}

local function newListener(rig: Types.AnimatingRig): AnimationEventListener
	local self: AnimationEventListener = {
		Rig = rig,
		TrackMarkerConnections = {},
	}

	return self
end

local function destroyListener(self: AnimationEventListener): ()
	for track, connectionArray in self.TrackMarkerConnections do
		for i, connection in connectionArray do
			connection:Disconnect()
		end

		table.clear(connectionArray)
	end

	table.clear(self.TrackMarkerConnections)
end

local function addRig(rig: Types.AnimatingRig): ()
	local animator = rig.Humanoid.Animator

	local listener = newListener(rig)
	listeners[rig] = listener

	local animatorConnection: RBXScriptConnection

	animatorConnection = animator.AnimationPlayed:Connect(function(track: AnimationTrack)
		local animationPath = AssetManager.GetAnimationPath(track.Animation.AnimationId)

		local keyframes = AssetManager.GetAnimationKeyframeMarkers(animationPath)
		if keyframes == nil then
			return
		end

		local connections = listener.TrackMarkerConnections
		connections[track] = {}

		for markerName in keyframes do
			table.insert(
				connections[track],
				track:GetMarkerReachedSignal(markerName):Connect(function(paramsString: string)
					return
				end)
			)
		end

		track.Destroying:Connect(function()
			table.clear(connections[track])
			connections[track] = nil
		end)
	end)

	rig.Destroying:Connect(function()
		animatorConnection:Disconnect()
		destroyListener(listener)
		listeners[rig] = nil
	end)
end

local AnimationEventPlayer = {
	AddRig = addRig,
}

return AnimationEventPlayer
