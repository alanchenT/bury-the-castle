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
	Item: string,
}

local function updateSources()
	local entity = Client.GetOwnedEntityOfClass("Character")

	if not entity then
		return
	end

	local character = entity :: Character
end

return function(properties: Properties)
	Update.UpdateSignal:Connect(function()
		updateSources()
	end)

	return create("Frame")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = properties.Position,
		Size = properties.Size,

		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
end
