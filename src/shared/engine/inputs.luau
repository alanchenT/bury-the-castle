local inputs = {
	MOUSE1 = true,
	MOUSE2 = true,
	MOUSE3 = true,

	SPACE = true,

	W = true,
	A = true,
	S = true,
	D = true,

	E = true,
	R = true,
	F = true,

	Z = true,
	X = true,
	C = true,

	V = true,

	M = true,
	N = true,
	L = true,
	COMMA = true,
	PERIOD = true,

	["1"] = true,
	["2"] = true,
	["3"] = true,
	["4"] = true,
	["5"] = true,
	["6"] = true,
	["7"] = true,
	["8"] = true,
	["9"] = true,
	["0"] = true,

	INVALID = true,
}

local default_keyboard_bindings = {
	[Enum.KeyCode.MouseLeftButton] = "MOUSE1",
	[Enum.KeyCode.MouseRightButton] = "MOUSE2",
	[Enum.KeyCode.MouseMiddleButton] = "MOUSE3",
	[Enum.KeyCode.Space] = "SPACE",

	[Enum.KeyCode.R] = "R",
	[Enum.KeyCode.F] = "F",
	[Enum.KeyCode.E] = "E",

	[Enum.KeyCode.Z] = "Z",
	[Enum.KeyCode.X] = "X",
	[Enum.KeyCode.C] = "C",

	[Enum.KeyCode.V] = "V",

	-- UI inputs
	[Enum.KeyCode.M] = "M",
	[Enum.KeyCode.N] = "N",
	[Enum.KeyCode.L] = "L",
	[Enum.KeyCode.Period] = "PERIOD",
	[Enum.KeyCode.Comma] = "COMMA",

	[Enum.KeyCode.W] = "W",
	[Enum.KeyCode.A] = "A",
	[Enum.KeyCode.S] = "S",
	[Enum.KeyCode.D] = "D",

	[Enum.KeyCode.One] = "1",
	[Enum.KeyCode.Two] = "2",
	[Enum.KeyCode.Three] = "3",
	[Enum.KeyCode.Four] = "4",
	[Enum.KeyCode.Five] = "5",
	[Enum.KeyCode.Six] = "6",
	[Enum.KeyCode.Seven] = "7",
	[Enum.KeyCode.Eight] = "8",
	[Enum.KeyCode.Nine] = "9",
	[Enum.KeyCode.Zero] = "0",
}

export type Input = keyof<typeof(inputs)>

return {
	inputs = inputs :: { [Input]: true },
	default_keyboard_bindings = default_keyboard_bindings,
}
