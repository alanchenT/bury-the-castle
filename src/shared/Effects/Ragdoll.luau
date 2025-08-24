local CollectionService = game:GetService("CollectionService")

local EffectsFolder = workspace:WaitForChild("Effects") :: Folder

type SocketSettings = {
	MaxFrictionTorque: number,
	UpperAngle: number,
	TwistLowerAngle: number,
	TwistUpperAngle: number,
}

local SOCKET_SETTINGS = {
	Head = { MaxFrictionTorque = 150, UpperAngle = 15, TwistLowerAngle = -15, TwistUpperAngle = 15 },
	UpperTorso = { MaxFrictionTorque = 50, UpperAngle = 20, TwistLowerAngle = -10, TwistUpperAngle = 30 },
	LowerTorso = { MaxFrictionTorque = 50, UpperAngle = 50, TwistLowerAngle = -50, TwistUpperAngle = 30 },
	UpperArm = { MaxFrictionTorque = 150, UpperAngle = 90, TwistLowerAngle = -45, TwistUpperAngle = 45 },
	LowerArm = { MaxFrictionTorque = 150, UpperAngle = 0, TwistLowerAngle = -5, TwistUpperAngle = 65 },
	UpperLeg = { MaxFrictionTorque = 150, UpperAngle = 40, TwistLowerAngle = -5, TwistUpperAngle = 20 },
	LowerLeg = { MaxFrictionTorque = 150, UpperAngle = 0, TwistLowerAngle = -45, TwistUpperAngle = 10 },
	Hand = { MaxFrictionTorque = 50, UpperAngle = 10, TwistLowerAngle = -45, TwistUpperAngle = 25 },
	Foot = { MaxFrictionTorque = 50, UpperAngle = 10, TwistLowerAngle = -45, TwistUpperAngle = 25 },
}

local RAGDOLL_COLLISION_GROUP = "Ragdoll"
local RAGDOLL_CLEANUP_TIME = 10 -- TODO: ConVar
local MAX_RAGDOLLS = 10 -- TOOD: ConVar

local activeRagdolls = {}

local function getSettings(limbName: string): SocketSettings?
	if SOCKET_SETTINGS[limbName] then
		return SOCKET_SETTINGS[limbName]
	end

	for limb, limbSettings in SOCKET_SETTINGS do
		if string.find(limbName, limb) then
			return limbSettings
		end
	end

	return SOCKET_SETTINGS.Head
end

local Ragdoll = {}
Ragdoll.__index = Ragdoll

type Fields = {
	Ragdoll: Model,
	Sockets: { BallSocketConstraint },
	AssemblyMass: number,
}

export type Ragdoll = setmetatable<Fields, { __index: typeof(Ragdoll) }>

function Ragdoll.DetachLimb(self: Ragdoll, limbName: string): ()
	for i, constraint in self.Sockets do
		local parent = constraint.Parent :: Instance
		if parent.Name == limbName then
			constraint:Destroy()
			continue
		end

		local a0 = constraint.Attachment0 :: Attachment
		local a1 = constraint.Attachment1 :: Attachment

		local parent0 = a0.Parent :: Instance
		local parent1 = a1.Parent :: Instance

		if parent0.Name == limbName or parent1.Name == limbName then
			constraint:Destroy()
		end
	end
end

function Ragdoll.DetachLimbs(self: Ragdoll, limbNameList: { [string]: true })
	for i, constraint in self.Sockets do
		local parent = constraint.Parent :: Instance

		if limbNameList[parent.Name] then
			constraint:Destroy()
		end
	end
end

function Ragdoll.Gib(self: Ragdoll, velocity: Vector3?): ()
	for i, part in self.Ragdoll:GetChildren() do
		-- Remove layered clothing because it gets messed up
		if part:IsA("Accessory") and part:FindFirstChildWhichIsA("WrapLayer", true) then
			part:Destroy()
		end
	end

	self:DetachLimbs({
		Head = true,
		LeftUpperArm = true,
		RightUpperArm = true,
		LeftUpperLeg = true,
		RightUpperLeg = true,
	})

	if not velocity then
		return
	end

	for i, part in self.Ragdoll:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end

		self:ApplyImpulseToLimb(part.Name, velocity)
	end
end

function Ragdoll.PivotTo(self: Ragdoll, cFrame: CFrame): ()
	local primaryPart = self.Ragdoll.PrimaryPart :: BasePart
	primaryPart.CFrame = cFrame
end

function Ragdoll.ApplyImpulse(self: Ragdoll, velocity: Vector3): ()
	local primaryPart = self.Ragdoll.PrimaryPart :: BasePart
	primaryPart:ApplyImpulse(velocity * self.AssemblyMass)
end

function Ragdoll.ApplyImpulseToLimb(self: Ragdoll, limbName: string, velocity: Vector3): ()
	local limb = self.Ragdoll:FindFirstChild(limbName) :: BasePart?
	if not limb then
		return
	end

	local massRatio = limb:GetMass() / self.AssemblyMass
	local adjustedForce = velocity * massRatio
	limb:ApplyImpulse(adjustedForce)
end

function Ragdoll.PlayAnimation(self: Ragdoll, animation: Animation, endedCallback: (Ragdoll, AnimationTrack) -> ()?): ()
	local humanoid = self.Ragdoll:FindFirstChild("Humanoid") :: Humanoid
	local animator = humanoid:FindFirstChildWhichIsA("Animator") :: Animator
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local track = animator:LoadAnimation(animation)

	track.Stopped:Connect(function()
		if endedCallback then
			endedCallback(self, track)
		end
	end)

	track:Play()
end

function Ragdoll.Stage(self: Ragdoll): ()
	local ragdoll = self.Ragdoll

	local humanoid = ragdoll:FindFirstChild("Humanoid") :: Humanoid
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	humanoid.EvaluateStateMachine = false
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local sockets = self.Sockets
	local primaryPart = ragdoll.PrimaryPart :: BasePart

	for i, child in ragdoll:GetChildren() do
		if child:IsA("Accessory") then -- Not sure if this is necessary
			local handle = child:FindFirstChild("Handle") :: BasePart?
			if handle then
				handle.CanCollide = true
				handle.CanTouch = false
				handle.Massless = true
			end

			continue
		end

		if not child:IsA("BasePart") then
			continue
		end

		child.CollisionGroup = "Ragdoll"

		child.CanCollide = (child ~= primaryPart)

		for k, motor in child:GetChildren() do
			if not motor:IsA("Motor6D") then
				continue
			end

			motor.Enabled = false

			local socket = Instance.new("BallSocketConstraint")
			socket.Parent = motor.Parent
			local a0 = Instance.new("Attachment")
			local a1 = Instance.new("Attachment")

			socket.Attachment0 = a0
			socket.Attachment1 = a1

			a0.Parent = motor.Part0
			a1.Parent = motor.Part1

			a0.CFrame = motor.C0
			a1.CFrame = motor.C1

			socket.LimitsEnabled = true
			socket.TwistLimitsEnabled = true
			socket.Restitution = 0.5

			local socketSettings = getSettings(child.Name)

			if socketSettings then
				socket.MaxFrictionTorque = socketSettings.MaxFrictionTorque
				socket.UpperAngle = socketSettings.UpperAngle
				socket.TwistLowerAngle = socketSettings.TwistLowerAngle
				socket.TwistLowerAngle = socketSettings.TwistLowerAngle
			end

			table.insert(sockets, socket)
		end
	end
end

function Ragdoll.Destroy(self: Ragdoll): ()
	table.remove(activeRagdolls, table.find(activeRagdolls, self))
	table.clear(self.Sockets)
	self.Ragdoll:Destroy()
end

local function new(model: Model)
	local assemblyMass = (model.PrimaryPart :: BasePart).AssemblyMass
	local ragdoll = model:Clone()

	local humanoid = ragdoll:FindFirstChild("Humanoid") :: Humanoid
	if not humanoid then -- I don't know how this would be possible but it happens???
		humanoid = Instance.new("Humanoid")
		humanoid.Parent = ragdoll
	end

	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local primaryPart = ragdoll.PrimaryPart :: BasePart
	primaryPart.Anchored = false
	primaryPart.CollisionGroup = RAGDOLL_COLLISION_GROUP

	local boundingBox = ragdoll:FindFirstChild("BoundingBox")
	if boundingBox then
		boundingBox:Destroy()
	end
	ragdoll.Parent = EffectsFolder

	CollectionService:AddTag(ragdoll, "Ragdoll")

	local self = {
		Ragdoll = ragdoll,
		Sockets = {},
		AssemblyMass = assemblyMass,
	}
	setmetatable(self, Ragdoll)

	task.delay(RAGDOLL_CLEANUP_TIME, function()
		self:Destroy()
	end)

	table.insert(activeRagdolls, self)

	return self
end

return {
	new = new,
}
