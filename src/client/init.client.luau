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

Simulation.Init()

print("Hello world, from client!ffg")
