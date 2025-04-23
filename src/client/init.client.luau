local Players = game:GetService("Players")

local Simulation = require("@Core/Simulation/Simulation")
local Network = require("@Network/Network")
local Rendering = require("@Core/Simulation/Rendering")

-- local Input = require("@Client/Input")

local Bomb = require("@Shared/Bombs/Bomb")
local Base = require("@Core/Game/Base")
local Character = require("@Shared/Character/Character")

local AssetManager = require("@Shared/Assets/AssetManager")

Simulation.Init()

print("Hello world, from client!ffg")
