local RunService = game:GetService("RunService")
local Types = require("@Types")
local Simulation = require("@Core/Simulation/Simulation")

local Bomb = require("@Shared/Bombs/Bomb")

local Protocol = require("@Network/Protocol")

--[[
local bufferTest = {
	Buffer = buffer.create(100000),
	Cursor = 0,
}

local format = Protocol.build(Protocol.table({
	A = Protocol.u16,
	B = Protocol.f16,
	cf = Protocol.cframe,
	C = Protocol.f32,
	D = Protocol.boolean,
	Vector = Protocol.vector3,
	tibby = Protocol.string(),
	Ary = Protocol.array(Protocol.f64),
	bf = Protocol.bitfield({
		Why = "b",
		A = 2,
		B = 3,
		C = 4,
		Hehe = 10,
	}),
}))

type Format = typeof(format.Typeof())

format.Serialize(bufferTest, {
	A = 12,
	B = -100.5,
	cf = CFrame.new(3, 4, 6),
	C = -3535.343,
	D = false,
	Vector = Vector3.new(-23.3, 23, 7),
	tibby = "hey",
	Ary = { 24.4353, -200023.3, 233 },
	bf = {
		Why = true,
		Hehe = true,
	},
})

bufferTest.Cursor = 0

print(format.Deserialize(bufferTest))
]]

task.wait(3)
local bomb = Bomb.new()

Simulation.Insert(bomb :: Types.Entity)
bomb:SetPosition(Vector3.new(-1.672, 14.86, -40.14))

print("Hello world, from server!")
