local gothamLink = "rbxasset://fonts/families/GothamSSm.json"
local arimoLink = "rbxasset://fonts/families/Arimo.json"

return {
	Fonts = {
		NormalBold = Font.new(gothamLink, Enum.FontWeight.Bold),
		NormalItalic = Font.new(gothamLink, Enum.FontWeight.Regular, Enum.FontStyle.Italic),
		NormalBoldItalic = Font.new(gothamLink, Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		Normal = Font.new(gothamLink),

		ArimoBold = Font.new(arimoLink, Enum.FontWeight.Bold),
		Arimo = Font.new(arimoLink),
	},

	Colors = {
		White = Color3.new(1, 1, 1),
		Black = Color3.new(0, 0, 0),

		Pearl = Color3.fromRGB(226, 223, 210),
		DarkGray = Color3.fromRGB(36, 36, 36),
		DarkGray2 = Color3.fromRGB(60, 60, 60),
		Gray = Color3.fromRGB(128, 128, 128),
		LightGray = Color3.fromRGB(153, 153, 153),
		Silver = Color3.fromRGB(192, 192, 192),
		CoolGray = Color3.fromRGB(211, 211, 211),
		Red = Color3.fromRGB(255, 0, 0),

		LimeGreen = Color3.fromRGB(175, 255, 2),
		Green = Color3.fromRGB(125, 255, 39),
		DarkGreen = Color3.fromRGB(19, 182, 54),
	},

	Padding = {},

	FontSize = {},

	Gradients = {},
}
