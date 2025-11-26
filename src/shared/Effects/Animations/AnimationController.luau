local Players = game:GetService("Players")

local RunContext = require("@Shared/RunContext")
local DynamicEnum = require("@Utilities/DynamicEnum")
local AnimationInstance = require("./AnimationInstance")
local Signal = require("@Utilities/Signal")

type AnimationInstance = AnimationInstance.AnimationInstance
type Signal<T...> = Signal.Signal<T...>
type DynamicEnum = DynamicEnum.DynamicEnum

export type AnimatingRig = Model & {
	Humanoid: Humanoid & {
		Animator: Animator,
	},
}

local function createAnimationTrack(rig: AnimatingRig, animation: Animation): AnimationTrack
	--local humanoid = rig:WaitForChild("Humanoid") :: Humanoid
	--local animator = humanoid:WaitForChild("Animator") :: Animator

	local track = rig.Humanoid.Animator:LoadAnimation(animation)
	track.Name = animation.Name -- Set the name of the track to the animation path

	return track
end

local AnimationController = {}
AnimationController.__index = AnimationController

type Fields = {
	Rig: AnimatingRig?,
	Instances: { [string]: AnimationInstance },
	PlayingAnimations: { [string]: AnimationInstance },

	AnimationAliases: DynamicEnum,
	GroupedAliases: { [string]: { string } },

	AnimationPlayed: Signal<string>,
}

export type AnimationController = setmetatable<Fields, { __index: typeof(AnimationController) }>

function AnimationController.IsAliasLoaded(self: AnimationController, aliasName: string): boolean
	return self.AnimationAliases:GetId(aliasName) ~= nil
end

function AnimationController.LoadAliases(self: AnimationController, aliasList: { string }): ()
	self.AnimationAliases:AddFromList(aliasList)
end

function AnimationController.DeclareAliasGroup(
	self: AnimationController,
	groupName: string,
	aliasesToGroup: { string }
): ()
	self.GroupedAliases[groupName] = aliasesToGroup
end

function AnimationController.LoadAnimation(
	self: AnimationController,
	alias: string,
	animation: Animation
): AnimationInstance
	self.AnimationAliases:Add(alias)

	local animationInstance = AnimationInstance.new(animation)
	self.Instances[alias] = animationInstance

	if self.Rig == nil then
		return animationInstance
	end

	animationInstance:SetTrack(createAnimationTrack(self.Rig, animation))
	return animationInstance
end

-- Call after the character is destroyed and we need to reload animation tracks for a new character model
function AnimationController.RecreateAnimationTracks(self: AnimationController): ()
	for alias, animationInstance in self.Instances do
		if self.Rig ~= nil then
			local newTrack = createAnimationTrack(self.Rig, animationInstance.Animation)
			animationInstance:SetTrack(newTrack)
		else
			animationInstance:SetTrack(nil)
		end
	end
end

function AnimationController.ResetAnimationProperties(self: AnimationController): ()
	for alias, animation in self.Instances do
		animation:ResetToDefaults()
	end
end

function AnimationController.SetRig(self: AnimationController, rig: AnimatingRig?): ()
	if rig == nil or rig == self.Rig then
		return
	end

	self.Rig = rig
	self:RecreateAnimationTracks()
end

function AnimationController.RemoveAnimation(self: AnimationController, alias: string): ()
	local animationInstance = self.Instances[alias]
	animationInstance:Destroy()

	self.Instances[alias] = nil
end

function AnimationController.Get(self: AnimationController, alias: string): AnimationInstance.AnimationInstance
	return self.Instances[alias]
end

function AnimationController.Play(self: AnimationController, alias: string): ()
	if self.GroupedAliases[alias] ~= nil then
		-- Do something different for animation groups
	end

	local animationInstance = self.Instances[alias]

	--[[
	if animationInstance == nil then
		warn(`No animation by the alias "{alias}" could be found`)
		return
	end
    ]]

	self.AnimationPlayed:Fire(alias)

	-- The client is the one playing the animation. Not the server
	if RunContext.IsServer and self.Rig and Players:GetPlayerFromCharacter(self.Rig) then
		return
	end

	animationInstance:Play()
end

function AnimationController.Stop(self: AnimationController, alias: string): ()
	-- The client is the one stopping the animation. Not the server
	if RunContext.IsServer and self.Rig and Players:GetPlayerFromCharacter(self.Rig) then
		return
	end

	local instance = self.Instances[alias]

	if not instance then
		return
	end

	local track = instance.Track
	if track == nil then
		return
	end

	if track.IsPlaying then
		instance:Stop()
	end
end

function AnimationController.StopAll(self: AnimationController): ()
	for alias, animationInstance in self.Instances do
		local track = animationInstance.Track
		if track == nil then
			continue
		end

		if track.IsPlaying then
			animationInstance:Stop()
		end
	end
end

function AnimationController.GetPlayingTrackAliases(self: AnimationController): { string }
	local names = {}
	for alias, animationInstance in self.Instances do
		local track = animationInstance.Track
		if track == nil then
			continue
		end

		if track.IsPlaying then
			table.insert(names, alias)
		end
	end

	return names
end

function AnimationController.IsPlaying(self: AnimationController, alias: string): boolean
	local animationInstance = self.Instances[alias]

	local track = animationInstance.Track
	if track == nil then
		return false
	end

	return track.IsPlaying
end

function AnimationController.Destroy(self: AnimationController): ()
	for alias, animationInstance in self.Instances do
		animationInstance:Destroy()
	end
end

local function new(rig: AnimatingRig?): AnimationController
	local self = {
		Rig = rig,
		Instances = {},
		PlayingAnimations = {},

		AnimationAliases = DynamicEnum.new(),
		GroupedAliases = {},

		AnimationPlayed = Signal.new(),
	}
	setmetatable(self, AnimationController)

	return self
end

return {
	new = new,
}
