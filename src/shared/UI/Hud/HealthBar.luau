local Character = require("@Shared/Character/Character")
local Styles = require("@UI/Styles")
local Update = require("@UI/Update")

local Vide = require("@Packages/vide")
local create, source, derive = Vide.create, Vide.source, Vide.derive

type Source<T> = Vide.Source<T>
type Character = Character.Character

export type Properties = {
	Position: UDim2,
	Size: UDim2,
}

local function updateSources(healthSource: Source<number>, maxHealthSource: Source<number>)
	local character = Update.GetLocalCharacter()
	if not character then
		healthSource(-1)
		return
	end

	healthSource(character.Values.Health.Value)
	maxHealthSource(character.Values.MaxHealth.Value)
end

return function(properties: Properties)
	local health = source(100)
	local maxHealth = source(health())

	Update.UpdateSignal:Connect(function()
		updateSources(health, maxHealth)
	end)

	local getHealthText = derive(function(): string
		return tostring(health()) .. " / " .. tostring(maxHealth())
	end)

	local isVisible = derive(function(): boolean
		return health() ~= -1
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,
		Visible = isVisible,

		create("TextLabel")({
			Text = getHealthText,

			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),

			BackgroundTransparency = 1,

			Font = Styles.Fonts.NormalBold :: any,
			TextScaled = true,
			TextColor3 = Styles.Colors.White,

			create("UITextSizeConstraint")({
				MaxTextSize = 48,
				MinTextSize = 16,
			}),

			create("UIStroke")({
				Thickness = 4,
			}),
		}),
	})
end
