local Players = game:GetService("Players")

local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local ConVar = require("@Shared/ConVar")
local Rendering = require("@Core/Simulation/Rendering")

-- local Input = require("@Client/Input")

local Base = require("@Core/Game/Base")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local Bomb = require("@Shared/Projectiles/Scripts/Bomb")
local Balloon = require("@Shared/Projectiles/Scripts/Balloon")
local PrimerCharge = require("@Shared/Projectiles/Scripts/PrimerCharge")
local Pickup = require("@Shared/Maps/Pickups/Pickup")
local Trigger = require("@Shared/Maps/Triggers/Trigger")

--[[
    Temp bullshit
]]
local Arrow = require("@Shared/Projectiles/Scripts/Arrow")

local AssetManager = require("@Shared/Assets/AssetManager")

local AnimationEventPlayer = require("@Shared/Effects/Animations/AnimationEventPlayer")
local ObjectCache = require("@Utilities/ObjectCache")

local PlayDeathEffects = require("@Client/PlayDeathEffects")

local ClientDataStore = require("@Client/ClientDataStore")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui

-- Disable default movement controls
do
	local playerScripts = localPlayer.PlayerScripts
	local rbxModule = playerScripts:WaitForChild("PlayerModule") :: ModuleScript

	local controls = (require(rbxModule) :: any):GetControls()
	controls:Disable()
end

Simulation.Init()

require("@Client/Camera")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local mount = Fluid.mount

local hud = require("@UI/Hud/Hud")
local mainMenu = require("@UI/Menu/MainMenu")

mount(function()
	usePx.mount()

	return {
		mainMenu(),
		hud(),
	}
end, playerGui)

local Client = require("@Core/Simulation/Client")

local playerKnockbackEvent = Network.Event("PlayerKnockback")
playerKnockbackEvent:Connect(function(params: { Velocity: Vector3 })
	local localCharacter = Client.GetOwnedEntityOfClass("Character") :: Character.Character?
	if not localCharacter then
		return
	end

	localCharacter:ApplyImpulse(params.Velocity)
end)

print("Hello world, from client!ffg")
