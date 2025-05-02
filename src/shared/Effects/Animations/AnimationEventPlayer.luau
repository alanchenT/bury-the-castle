local Types = require("@Types")

local AssetManager = require("@Shared/Assets/AssetManager")

type AnimatingRig = Types.AnimatingRig
type AnimationEventListener = {
	Rig: AnimatingRig,
	TrackMarkerConnections: { [AnimationTrack]: { RBXScriptConnection } },
}

local listeners: { [AnimatingRig]: AnimationEventListener } = {}

local function newListener(rig: AnimatingRig): AnimationEventListener
	local self = {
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

local function addRig(rig: AnimatingRig): ()
	local animator = rig.Humanoid.Animator

	local listener = newListener(rig)
	listeners[rig] = listener

	local animatorConnection: RBXScriptConnection

	animatorConnection = animator.AnimationPlayed:Connect(function(track: AnimationTrack)
		local id = tonumber(string.match(track.Animation.AnimationId, "%d+"))

		if not id then
			return
		end

		local animationPath = AssetManager.GetAnimationPath(id)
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

-- Definitely not the right event...
workspace.ChildAdded:Connect(function(instance: Instance)
	if not instance:IsA("Model") then
		return
	end

	local humanoid = instance:FindFirstChild("Humanoid")
	if not humanoid then
		return
	end

	addRig(instance :: any)
end)

return nil
