local RunContext = require("@Shared/RunContext")
local Globals = require("@Shared/Globals")
local InputState = require("@Shared/Input/InputState")
local TableUtilities = require("@Utilities/TableUtilities")
local MathUtilities = require("@Utilities/MathUtilities")
local Signal = require("@Utilities/Signal")

type InputState = InputState.InputState
type Signal<T...> = Signal.Signal<T...>

export type MovementProperties = {
	GroundMaxSpeed: number,
	GroundAcceleration: number,
	GroundDeceleration: number,
	GroundFriction: number,

	AirMaxSpeed: number,
	AirAcceleration: number,
	AirDeceleration: number,
	AirFriction: number,

	MaxAirControl: number,
	AirControlGain: number,

	JumpVelocity: number,
}

local DEFAULT_MOVEMENT_PROPERTIES = {
	GroundMaxSpeed = 17,
	GroundAcceleration = 10,
	GroundDeceleration = 17,
	GroundFriction = 7,

	AirMaxSpeed = 17,
	AirAcceleration = 32,
	AirDeceleration = 16,
	AirFriction = 2,

	MaxAirControl = 1.5,
	AirControlGain = 0.1,

	JumpVelocity = 40,
}

local CONTROLS = {
	Up = "W",
	Left = "A",
	Right = "D",
	Down = "S",

	Jump = "SPACE",
}

local ADD_LENGTH_EPSILON = 0.025

local COLLISION_SHAPECAST_DIRECTIONS: { Vector3 } = { Vector3.zAxis, -Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis }

local function getVelocity(self: MovementController): Vector3
	if self.Humanoid == nil then
		return Vector3.zero
	end

	local characterModel = self.Humanoid.Parent :: Model
	local primaryPart = characterModel.PrimaryPart :: BasePart

	return primaryPart.AssemblyLinearVelocity
end

local function primaryPartShapecast(self: MovementController, direction: Vector3): RaycastResult?
	if self.Humanoid == nil then
		return nil
	end

	local characterModel = self.Humanoid.Parent :: Model
	local primaryPart = characterModel.PrimaryPart :: BasePart

	local queryParams = RaycastParams.new()
	queryParams.CollisionGroup = "Default"
	queryParams.FilterType = Enum.RaycastFilterType.Exclude
	queryParams.FilterDescendantsInstances = { characterModel }

	return workspace:Shapecast(primaryPart, direction, queryParams)
end

local function resolveCollisions(self: MovementController): ()
	if self.Humanoid == nil then
		return
	end

	-- -Z, +Z, -X, +X shapecasts
	for i = 1, 4 do
		local direction = COLLISION_SHAPECAST_DIRECTIONS[i]

		local results = primaryPartShapecast(self, direction)

		if results then -- This messes with climbing. Disable it?
			local clippedVelocity = MathUtilities.ClipVector(self.MoveVelocity, results.Normal)
			self.MoveVelocity = Vector3.new(clippedVelocity.X, 0, clippedVelocity.Z)

			-- local clippedImpulse = MathUtilities.ClipVector(self.Impulse, results.Normal)
			self.Impulse = Vector3.zero

			return
		end
	end
end

local function setInputDirection(self: MovementController): ()
	local vertical = 0
	local horizontal = 0

	local inputState = self.InputState

	if inputState:IsHeld(CONTROLS.Up) then
		vertical -= 1
	end

	if inputState:IsHeld(CONTROLS.Down) then
		vertical += 1
	end

	if inputState:IsHeld(CONTROLS.Left) then
		horizontal -= 1
	end

	if inputState:IsHeld(CONTROLS.Right) then
		horizontal += 1
	end

	self.InputDirection = Vector3.new(horizontal, 0, vertical)
end

local function accelerate(
	currentVelocity: Vector3,
	wishDirection: Vector3,
	wishSpeed: number,
	acceleration: number
): Vector3
	local currentSpeed = currentVelocity:Dot(wishDirection)
	local maxAddSpeed = wishSpeed - currentSpeed

	-- Don't have to accelerate further if we've hit the wish speed
	if maxAddSpeed <= 0 then
		return currentVelocity
	end

	local deltaTime = Globals.DELTA_TIME

	local addSpeed = wishSpeed * acceleration * deltaTime

	-- Limit how much speed we're adding
	if addSpeed > maxAddSpeed then
		addSpeed = maxAddSpeed
	end

	local xVelocity = currentVelocity.X + addSpeed * wishDirection.X
	local zVelocity = currentVelocity.Z + addSpeed * wishDirection.Z

	return Vector3.new(xVelocity, 0, zVelocity)
end

local function applyFriction(currentVelocity: Vector3, friction: number, deceleration: number): Vector3
	local currentSpeed = Vector3.new(currentVelocity.X, 0, currentVelocity.Z).Magnitude

	local drop = deceleration * friction * Globals.DELTA_TIME
	local newSpeed = currentSpeed - drop

	if newSpeed < 0 then
		newSpeed = 0
	end

	local speedMultiplier = 0
	if currentSpeed > 0 then
		speedMultiplier = newSpeed / currentSpeed
	end

	local xVelocity = currentVelocity.X * speedMultiplier
	local zVelocity = currentVelocity.Z * speedMultiplier

	return Vector3.new(xVelocity, 0, zVelocity)
end

local function getWishDirection(self: MovementController): Vector3
	local wishDirection = workspace.CurrentCamera.CFrame:VectorToWorldSpace(self.InputDirection)

	-- Zero out Y component
	wishDirection = Vector3.new(wishDirection.X, 0, wishDirection.Z)

	-- Normalize if we want to move
	if wishDirection ~= Vector3.zero then
		wishDirection = wishDirection.Unit
	end

	return wishDirection
end

local function jump(self: MovementController): ()
	self.IsJumpQueued = false
	if self.Humanoid == nil then
		return
	end

	self.IsGrounded = false

	self.Humanoid.JumpPower = self.MovementProperties.JumpVelocity
	self.Humanoid.Jump = true
end

local function airMove(self: MovementController): ()
	self.MoveVelocity =
		applyFriction(self.MoveVelocity, self.MovementProperties.AirFriction, self.MovementProperties.AirDeceleration)
	self.Impulse =
		applyFriction(self.Impulse, self.MovementProperties.AirFriction, self.MovementProperties.AirDeceleration)

	local wishDirection = getWishDirection(self)
	local wishSpeed = wishDirection.Magnitude * self.MovementProperties.AirMaxSpeed

	self.MoveVelocity = accelerate(
		self.MoveVelocity,
		wishDirection,
		wishSpeed,
		self.MovementProperties.AirAcceleration * self.AirControl
	)
end

local function groundMove(self: MovementController): ()
	-- Don't apply friction if we're about to jump (for bhopping)
	if self.IsJumpQueued == false then
		self.MoveVelocity = applyFriction(
			self.MoveVelocity,
			self.MovementProperties.GroundFriction,
			math.max(self.MoveVelocity.Magnitude, self.MovementProperties.GroundDeceleration)
		)
	end

	self.Impulse = applyFriction(
		self.Impulse,
		self.MovementProperties.GroundFriction,
		math.max(self.Impulse.Magnitude, self.MovementProperties.GroundDeceleration)
	)

	local wishDirection = getWishDirection(self)

	-- The speed we desire (the maximum speed possible or 0 if we decide not to move)
	local wishSpeed = wishDirection.Magnitude * self.MovementProperties.GroundMaxSpeed

	self.MoveVelocity =
		accelerate(self.MoveVelocity, wishDirection, wishSpeed, self.MovementProperties.GroundAcceleration)

	-- Jumping
	if self.IsJumpQueued == true then
		jump(self)
	end
end

local function queueJump(self: MovementController): ()
	local inputState = self.InputState

	-- TODO: Bunny hop mode (this is always active if enabled)

	-- if inputState:IsHeld(CONTROLS.Jump) then
	-- 	self.IsJumpQueued = true
	-- end

	if inputState:JustHeld(CONTROLS.Jump) then
		self.IsJumpQueued = true
	end

	if inputState:JustReleased(CONTROLS.Jump) then
		self.IsJumpQueued = false
	end
end

local function updateIsGrounded(self: MovementController): ()
	if self.Humanoid == nil then
		return
	end

	--self.IsGrounded = self.Humanoid.FloorMaterial ~= Enum.Material.Air

	-- Allow for rampsliding
	local currentVelocity = getVelocity(self)
	if currentVelocity.Y > self.MovementProperties.JumpVelocity / 3 then
		self.IsGrounded = false
		return
	end

	--self.IsGrounded = self.Humanoid.FloorMaterial ~= Enum.Material.Air

	local result = primaryPartShapecast(self, -Vector3.yAxis * (self.Humanoid.HipHeight + ADD_LENGTH_EPSILON))
	if result == nil then -- Nothing below us? We must be flying!
		self.IsGrounded = false
		return
	end

	--[[
        if angle < MAX_SLOPE then
            self.IsGrounded = true
        else
            self.IsGrounded = false
            self.MoveVelocity = PhysicsUtilities.ClipVector(self.MoveVelocity, result.Normal)
        end
        ]]

	-- Fire ground collision signal
	self.AirControl = 0

	if not self.IsGrounded then
		self.IsGrounded = true

		self.Grounded:Fire(currentVelocity)
	end
end

local function updateAirControl(self: MovementController): ()
	if self.IsGrounded then
		self.AirControl = 0
		return
	end

	self.AirControl += self.MovementProperties.AirControlGain

	if self.AirControl > self.MovementProperties.MaxAirControl then
		self.AirControl = self.MovementProperties.MaxAirControl
	end
end

local MovementController = {}
MovementController.__index = MovementController

type Fields = {
	InputState: InputState,
	InputDirection: Vector3,
	MoveVelocity: Vector3,
	AirControl: number,

	Humanoid: Humanoid?,
	MovementProperties: MovementProperties,

	IsJumpQueued: boolean,
	IsGrounded: boolean,

	Impulse: Vector3,

	Grounded: Signal<Vector3>,
}

export type MovementController = setmetatable<Fields, { __index: typeof(MovementController) }>

-- For external pushes
function MovementController.ApplyImpulse(self: MovementController, velocity: Vector3): ()
	self.MoveVelocity += Vector3.new(velocity.X, 0, velocity.Z)

	if self.Humanoid then
		local parent = self.Humanoid:FindFirstAncestorWhichIsA("Model") :: Model?
		if parent then
			local primaryPart = parent.PrimaryPart :: BasePart
			primaryPart.AssemblyLinearVelocity += Vector3.new(0, velocity.Y, 0)
		end
	end
end

function MovementController.SetHumanoid(self: MovementController, humanoid: Humanoid?): ()
	self.Humanoid = humanoid

	self.MoveVelocity = Vector3.zero
	self.Impulse = Vector3.zero
end

-- Type warcrime
function MovementController.SetMovementProperties(
	self: MovementController,
	properties: {
		[keyof<MovementProperties>]: index<MovementProperties, keyof<MovementProperties>>,
	}
): ()
	self.MovementProperties = TableUtilities.Reconcile(properties, DEFAULT_MOVEMENT_PROPERTIES)
end

function MovementController.Update(self: MovementController): ()
	setInputDirection(self)

	if self.Humanoid == nil then
		return
	end

	updateIsGrounded(self)
	resolveCollisions(self)
	queueJump(self)

	if self.IsGrounded then
		groundMove(self)
	else
		airMove(self)
	end

	updateAirControl(self)

	--[[
	if self.InputState:JustHeld("1") then
		self.MoveVelocity += 100 * self.Humanoid.MoveDirection
	end
    ]]

	local totalVelocity = self.MoveVelocity + self.Impulse

	local moveDirection = Vector3.zero
	if totalVelocity ~= Vector3.zero then
		moveDirection = totalVelocity.Unit
	end

	self.Humanoid.WalkSpeed = totalVelocity.Magnitude
	self.Humanoid:Move(moveDirection, false)
end

local function new(inputState: InputState): MovementController
	local self = {
		InputState = inputState,
		InputDirection = Vector3.zero,
		MoveVelocity = Vector3.zero,
		AirControl = 1,

		Humanoid = nil :: Humanoid?,
		MovementProperties = DEFAULT_MOVEMENT_PROPERTIES,

		IsJumpQueued = false,
		IsGrounded = true,

		Impulse = Vector3.zero,

		Grounded = Signal.new(),
	}
	setmetatable(self, MovementController)

	return self
end

return {
	new = new,
}
