local AssetManager = require("@Shared/Assets/AssetManager")
local Signal = require("@Utilities/Signal")
local NumberValue = require("@Utilities/NumberValue")

type NumberValue = NumberValue.NumberValue
type Signal<T...> = Signal.Signal<T...>

export type AnimationProperties = {
	Weight: number,
	Speed: number,
	FadeTime: number,
	Looped: boolean,
	Priority: Enum.AnimationPriority,

	[string]: never,
}

local SPEED_MODIFIER_NAME = "BASE_SPEED_SCALAR"

-- Dumb cast
local DEFUALT_ANIMATION_PROPERTIES: AnimationProperties = {
	Weight = 1,
	Speed = 1,
	FadeTime = 0.00001,
	Looped = false,
	Priority = Enum.AnimationPriority.Action :: any,
}

local AnimationInstance = {}
AnimationInstance.__index = AnimationInstance

type Fields = {
	Track: AnimationTrack?,
	Animation: Animation,
	Properties: AnimationProperties,
	KeyframeMarkers: { [string]: number }?,
	MarkerSignal: Signal<string, string>,
	ForceStopped: boolean,

	MarkerConnections: { RBXScriptConnection },

	TrackLength: NumberValue,
}

export type AnimationInstance = setmetatable<Fields, { __index: typeof(AnimationInstance) }>

-- Note: 0,5 speed means 2x as fast, so it's the default length / adjusted length
function AnimationInstance.GetPlaybackSpeed(self: AnimationInstance): number
	if self.Track == nil then
		return 1
	end

	return self.Track.Length / self.TrackLength.Value
end

function AnimationInstance.ClearMarkerConnections(self: AnimationInstance): ()
	for i, connection in self.MarkerConnections do
		connection:Disconnect()
	end
	table.clear(self.MarkerConnections)
end

function AnimationInstance.CreateMarkerConnections(self: AnimationInstance): ()
	self:ClearMarkerConnections()

	if self.Track == nil then
		return
	end

	if self.KeyframeMarkers ~= nil then
		for markerName, time in self.KeyframeMarkers do
			table.insert(
				self.MarkerConnections,
				self.Track:GetMarkerReachedSignal(markerName):Connect(function(paramString: string)
					-- TODO: Parse the param string
					self.MarkerSignal:Fire(markerName, paramString)
				end)
			)
		end
	end

	-- Stopped connection (always present)
	table.insert(
		self.MarkerConnections,
		self.Track.Stopped:Connect(function()
			if self.ForceStopped == true then
				self.MarkerSignal:Fire("STOPPED", "ForceStopped")
				self.ForceStopped = false
			else
				self.MarkerSignal:Fire("STOPPED", "")
			end
		end)
	)
end

-- TODO: Type function: properties is a sub-table!
-- Type warcrime
function AnimationInstance.SetProperties(
	self: AnimationInstance,
	properties: {
		[keyof<AnimationProperties>]: index<AnimationProperties, keyof<AnimationProperties>>,
	}
): ()
	for key, value in properties do
		self.Properties[key] = value
	end

	self.TrackLength:SetModifierValue(SPEED_MODIFIER_NAME, self.Properties.Speed)

	self:UpdateTrackProperties()
end

function AnimationInstance.ResetToDefaults(self: AnimationInstance): ()
	self:SetProperties(DEFUALT_ANIMATION_PROPERTIES)
	self:UpdateTrackProperties()
end

function AnimationInstance.Pause(self: AnimationInstance): ()
	if not self.Track then
		return
	end

	self.Track:AdjustSpeed(0)
end

function AnimationInstance.Reverse(self: AnimationInstance): ()
	if not self.Track then
		return
	end

	self.Track:AdjustSpeed(-self:GetPlaybackSpeed())
end

--[[
	Pass "nil" as the second argument to destroy the current track
]]
function AnimationInstance.SetTrack(self: AnimationInstance, track: AnimationTrack?): ()
	local previousTrack = self.Track
	if previousTrack then
		self:ClearMarkerConnections()
		previousTrack:Destroy()
		self.Track = nil
	end

	if track ~= nil then
		self.Track = track
		self:ClearMarkerConnections()
		self.TrackLength:SetBaseValue(track.Length)

		self:CreateMarkerConnections()
	end
end

function AnimationInstance.GetAdjustedTimeOfKeyframeMarker(self: AnimationInstance, markerName: string): number
	if self.KeyframeMarkers == nil then
		warn(`The animation track (path: {self.Animation.Name}) does not have any named markers`)
		return 0
	end

	return self:GetPlaybackSpeed() * self.KeyframeMarkers[markerName]
end

-- Call before playing the animation!
function AnimationInstance.UpdateTrackProperties(self: AnimationInstance): ()
	local track = self.Track
	if track == nil then
		return
	end

	local properties = self.Properties

	track:AdjustSpeed(self:GetPlaybackSpeed())
	track:AdjustWeight(properties.Weight, properties.FadeTime)

	track.Looped = properties.Looped

	-- Dumb cast
	track.Priority = properties.Priority :: any
end

function AnimationInstance.Play(self: AnimationInstance): ()
	if self.Track == nil then
		return
	end

	if self.Track.IsPlaying then
		self:Stop()
	end

	-- Wow, I write terrible code
	self.ForceStopped = false

	self:UpdateTrackProperties()

	self.Track:Play(self.Properties.FadeTime, self.Properties.Weight, self:GetPlaybackSpeed())
end

function AnimationInstance.Stop(self: AnimationInstance): ()
	if self.Track == nil then
		return
	end

	self.ForceStopped = true
	self.Track:Stop(0)
end

--[[
	Disconnect RBXScriptConnections
]]
function AnimationInstance.Destroy(self: AnimationInstance): ()
	for i, connection in self.MarkerConnections do
		connection:Disconnect()
	end
	table.clear(self.MarkerConnections)

	if self.Track ~= nil then
		self.Track:Destroy()
	end
end

local function new(animation: Animation): AnimationInstance
	local animationPath = animation.Name

	local self = {
		Track = nil,
		Animation = animation,
		Properties = table.clone(DEFUALT_ANIMATION_PROPERTIES),
		KeyframeMarkers = AssetManager.GetAnimationKeyframeMarkers(animationPath),
		MarkerSignal = Signal.new(),
		ForceStopped = false,

		MarkerConnections = {},

		-- You can add any modifiers you'd like into this
		TrackLength = NumberValue.new(-1),
	} :: Fields
	setmetatable(self, AnimationInstance)

	self:CreateMarkerConnections()

	self.TrackLength:AddModifier({
		Name = SPEED_MODIFIER_NAME,
		Type = "Scale",
		Value = 1,
	})

	-- Automatically adjust playback speed if our modifiers change mid-animation
	self.TrackLength.ValueChangedSignal:Connect(function(oldValue: number, newValue: number)
		if self.Track == nil then
			return
		end

		self.Track:AdjustSpeed(self:GetPlaybackSpeed())
	end)

	return self
end

return {
	new = new,
}
