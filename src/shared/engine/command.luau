local types = require("./types")
local dt = require("./dt")
local inputs = require("./inputs")

type Input = types.Input
export type CommandId = number

export type Command = {
	client_tick: number,
	creation_time: number,
	id: CommandId,

	pitch: number,
	yaw: number,

	inputs: { [Input]: any },
}

local DUMMY_COMMAND: Command = {
	client_tick = 0,
	creation_time = 0,
	id = 0,

	pitch = 0,
	yaw = 0,

	inputs = {},
}

local command_serdes = dt.struct({
	client_tick = dt.u32,
	creation_time = dt.f64,
	id = dt.u32,

	pitch = dt.f32,
	yaw = dt.f32,

	inputs = dt.bitfield(inputs.inputs),
})

local command = {
	serdes = command_serdes,
	DUMMY_COMMAND = DUMMY_COMMAND,
}

return command
