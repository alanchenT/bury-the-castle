local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()
local IS_CLIENT = RunService:IsClient()

local Types = require("@Types")

type Entity = Types.Entity

type Simulation = {
	CurrentTick: () -> number,
	LocalEntities: { Entity },
	NetworkedEntities: { Entity },
	Insert: (entity: Entity) -> (),
	Remove: (entity: Entity) -> (),
}

local module = if IS_SERVER then require("./Server") else require("./Client")

local Simulation = {}

Simulation.LocalEntities = module.LocalEntities
Simulation.NetworkedEntities = module.NetworkedEntities
Simulation.Insert = module.Insert
Simulation.Remove = module.Remove

function Simulation.CurrentTick()
	return module.CurrentTick
end

return Simulation :: Simulation
