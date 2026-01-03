local UserInputService = game:GetService("UserInputService")

local styles = require("@ui/styles")
local use_px = require("@ui/use_px")
local client_input = require("@engine/client/client_input")

local fluid = require("@pkg/fluid")
local create = fluid.create
local derive = fluid.derive

type UsedAs<T> = fluid.UsedAs<T>
type Input = client_input.Input

return function(properties: {
	input: Input,
	size: UsedAs<UDim2>,
	position: UsedAs<UDim2>?,
	background_color: UsedAs<Color3>?,
	visible: (() -> boolean)?,
})
	-- TOOD: Support client changing corresponding key codes (will have to be done in Input)
	local text = derive(function()
		local enum = client_input.get_key_code_for_input(properties.input)
		if not enum then
			return ""
		end

		return UserInputService:GetStringForKeyCode(enum)
	end)

	local is_visible = derive(function()
		if properties.visible then
			return properties.visible()
		end

		return text() ~= ""
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.position,
		Size = properties.size,
		BackgroundColor3 = properties.background_color or styles.colors.dark_gray,
		Visible = is_visible,

		create("UICorner")({
			CornerRadius = use_px(UDim.new(0, 10)),
		}),

		create("UIStroke")({
			Thickness = use_px(4),
			Color = styles.colors.black,
		}),

		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,

			FontFace = styles.fonts.gotham_bold,
			Text = text,
			TextSize = use_px(24),
			TextColor3 = styles.colors.white,

			create("UIStroke")({
				Thickness = use_px(4),
				Color = styles.colors.black,
			}),
		}),
	})
end
