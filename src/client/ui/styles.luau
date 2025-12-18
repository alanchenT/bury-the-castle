local GOTHAM = "rbxasset://fonts/families/GothamSSm.json"
local ARIMO = "rbxasset://fonts/families/Arimo.json"

return {
	fonts = {
		gotham_bold = Font.new(GOTHAM, Enum.FontWeight.Bold),
		gotham_italic = Font.new(GOTHAM, Enum.FontWeight.Regular, Enum.FontStyle.Italic),
		gotham_bold_italic = Font.new(GOTHAM, Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		gotham = Font.new(GOTHAM),

		arimo_bold = Font.new(ARIMO, Enum.FontWeight.Bold),
		arimo = Font.new(ARIMO),
	},

	colors = {
		white = Color3.new(1, 1, 1),
		black = Color3.new(0, 0, 0),

		pearl = Color3.fromRGB(226, 223, 210),
		darker_gray = Color3.fromRGB(36, 36, 36),
		dark_gray = Color3.fromRGB(60, 60, 60),
		gray = Color3.fromRGB(128, 128, 128),
		light_gray = Color3.fromRGB(153, 153, 153),
		silver = Color3.fromRGB(192, 192, 192),
		cool_gray = Color3.fromRGB(211, 211, 211),
		red = Color3.fromRGB(255, 0, 0),

		lime_green = Color3.fromRGB(175, 255, 2),
		green = Color3.fromRGB(125, 255, 39),
		dark_green = Color3.fromRGB(19, 182, 54),
	},

	paddings = {},

	font_sizes = {},

	gradients = {},
}
