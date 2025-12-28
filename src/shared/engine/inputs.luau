local inputs = {
	mouse_1 = true,
	mouse_2 = true,
	mouse_3 = true,

	space = true,

	w = true,
	a = true,
	s = true,
	d = true,

	e = true,
	r = true,
	f = true,

	z = true,
	x = true,
	c = true,

	v = true,

	m = true,
	n = true,
	l = true,
	comma = true,
	period = true,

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

	invalid = true,
}

local default_keyboard_bindings = {
	[Enum.KeyCode.MouseLeftButton] = "mouse_1",
	[Enum.KeyCode.MouseRightButton] = "mouse_2",
	[Enum.KeyCode.MouseMiddleButton] = "mouse_3",
	[Enum.KeyCode.Space] = "space",

	[Enum.KeyCode.R] = "r",
	[Enum.KeyCode.F] = "f",
	[Enum.KeyCode.E] = "e",

	[Enum.KeyCode.Z] = "z",
	[Enum.KeyCode.X] = "x",
	[Enum.KeyCode.C] = "c",

	[Enum.KeyCode.V] = "v",

	-- UI inputs
	[Enum.KeyCode.M] = "m",
	[Enum.KeyCode.N] = "n",
	[Enum.KeyCode.L] = "l",
	[Enum.KeyCode.Period] = "period",
	[Enum.KeyCode.Comma] = "comma",

	[Enum.KeyCode.W] = "w",
	[Enum.KeyCode.A] = "a",
	[Enum.KeyCode.S] = "s",
	[Enum.KeyCode.D] = "d",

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
