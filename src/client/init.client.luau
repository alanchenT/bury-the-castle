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

local AssetManager = require("@Shared/Assets/AssetManager")

local AnimationEventPlayer = require("@Shared/Effects/Animations/AnimationEventPlayer")
local ObjectCache = require("@Utilities/ObjectCache")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui

-- This is stupid
-- local ReplicatedStorage = game:GetService("ReplicatedStorage")
-- for i, instance in ReplicatedStorage:GetDescendants() do
-- 	if instance:IsA("ModuleScript") then
-- 		local r = require(instance) :: any
-- 	end
-- end

Simulation.Init()

require("@Client/Camera")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")
local root = Vide.root

local hud = require("@UI/Hud/Hud")
root(function()
	usePx.mount()
	hud().Parent = playerGui
end)

print("Hello world, from client!ffg")
