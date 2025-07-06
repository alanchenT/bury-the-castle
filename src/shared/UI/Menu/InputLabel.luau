--!nonstrict
local UserInputService = game:GetService("UserInputService")

local Styles = require("@UI/Styles")
local Input = require("@Client/Input")

local Vide = require("@Packages/vide")
local usePx = require("@Packages/usePx")

local create = Vide.create
local derive = Vide.derive
local effect = Vide.effect
local source = Vide.source

type Readable<T> = Vide.Readable<T>
type Input = Input.Input

return function(properties: {
	Input: Input,
	Size: Readable<UDim2>,
	Position: Readable<UDim2>?,
	BackgroundColor: Readable<Color3>?,
	Visible: Readable<UDim2>?,
})
	-- TOOD: Support client changing corresponding key codes (will have to be done in Input)
	local text = derive(function()
		local enum = Input.GetKeyCodeForInput(properties.Input)
		if not enum then
			return ""
		end

		return UserInputService:GetStringForKeyCode(enum)
	end)

	local isVisible = derive(function()
		if properties.Visible then
			return properties.Visible()
		end

		return text() ~= ""
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,
		BackgroundColor3 = properties.BackgroundColor or Styles.Colors.DarkGray,
		Visible = isVisible,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 10)),
		}),

		create("UIStroke")({
			Thickness = usePx(4),
			Color = Styles.Colors.Black,
		}),

		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,

			FontFace = Styles.Fonts.NormalBold,
			Text = text,
			TextSize = usePx(24),
			TextColor3 = Styles.Colors.White,

			create("UIStroke")({
				Thickness = usePx(4),
				Color = Styles.Colors.Black,
			}),
		}),
	})
end
