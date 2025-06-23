local RunService = game:GetService("RunService")

local Client = require("@Core/Simulation/Client")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Signal = require("@Utilities/Signal")

local Vide = require("@Packages/vide")
local source = Vide.source

type Source<T> = Vide.Source<T>
type Signal<T...> = Signal.Signal<T...>
type Character = Character.Character

local uiUpdateSignal = Signal.new() :: Signal<number>

local characterEntityIdSource = source() :: Source<number>

local function getLocalCharacter(): Character?
	local id = characterEntityIdSource()
	local entity = Simulation.FromId(id)

	if id == -1 or not entity then
		return nil
	end

	return entity :: Character
end

RunService.PostSimulation:Connect(function(deltaTime: number)
	local characterEntity = Client.GetOwnedEntityOfClass("Character")

	if not characterEntity then
		characterEntityIdSource(-1)
	else
		characterEntityIdSource(characterEntity.Id)
	end

	uiUpdateSignal:Fire(deltaTime)
end)

return {
	UpdateSignal = uiUpdateSignal,
	GetLocalCharacter = getLocalCharacter,
	CharacterEntityId = characterEntityIdSource,
}
