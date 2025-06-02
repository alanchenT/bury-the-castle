local Players = game:GetService("Players")

local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Rendering = require("@Core/Simulation/Rendering")

-- local Input = require("@Client/Input")

local Base = require("@Core/Game/Base")
local Character = require("@Shared/Character/Character")
local Projectile = require("@Shared/Projectiles/Projectile")
local Pickup = require("@Shared/Maps/Pickups/Pickup")

local AssetManager = require("@Shared/Assets/AssetManager")

local AnimationEventPlayer = require("@Shared/Effects/Animations/AnimationEventPlayer")
local ObjectCache = require("@Utilities/ObjectCache")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui

Simulation.Init()

local Vide = require("@Packages/vide")
local root = Vide.root

local hud = require("@UI/Hud/Hud")
root(function()
	hud().Parent = playerGui
end)

print("Hello world, from client!ffg")
