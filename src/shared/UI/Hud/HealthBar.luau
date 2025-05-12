--!nonstrict

local Client = require("@Core/Simulation/Client")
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

local function updateSources(healthSource: Source<number>)
	local entity = Client.GetOwnedEntityOfClass("Character")

	if not entity then
		healthSource(-1)
		return
	end

	local character = entity :: Character
	healthSource(character.Values.Health)
end

return function(properties: Properties)
	local health = source(100)

	Update.UpdateSignal:Connect(function()
		updateSources(health)
	end)

	local getHealthText = derive(function(): string
		print("Updated", health())
		return tostring(health())
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,

		create("TextLabel")({
			Text = getHealthText,

			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),

			BackgroundTransparency = 1,

			Font = Styles.Fonts.NormalBold,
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
