local RunService = game:GetService("RunService")

local Types = require("@Types")
local Client = require("@Core/Simulation/Client")
local Input = require("@Client/Input")
local Simulation = require("@Core/Simulation/Simulation")
local Character = require("@Shared/Character/Character")
local Signal = require("@Utilities/Signal")

local Fluid = require("@Packages/Fluid")
local source = Fluid.source

type Source<T> = Fluid.Source<T>
type Signal<T...> = Signal.Signal<T...>
type Character = Character.Character
type InputInfo = Input.InputInfo

export type Layer = "MainMenu" | "Backpack" | "Hud" | "Loadouts" | "ClassSelection"

export type ExpectedServerYieldTime = "Slow" | "Fast"
export type ServerYieldInfo = {
	IsYielding: boolean,
	ExpectedServerYieldTime: ExpectedServerYieldTime,
	Reason: string,
	Response: any,
	StartTime: number,
}

local uiUpdateSignal = Signal.new() :: Signal<number>

local characterSource = source(nil) :: Source<Character?>
local loadoutUsed = source(1) :: Source<number>
local serverYieldStatus = source({
	IsYielding = false,
	YieldType = "Fast",
	Reason = "",
	Response = "",
	StartTime = -1,
}) :: Source<ServerYieldInfo>

local backpackQuery = source({}) :: Source<Types.ItemQuery>
local isEditingLoadout = source(false)

local layerInputs = {
	M = "MainMenu",
	N = { "MainMenu", "Backpack" },
	L = { "MainMenu", "Loadouts" },
	COMMA = { "MainMenu", "ClassSelection" },
} :: { [Input.Input]: Layer | { Layer } }

local layerStack = {} :: { Layer }
local layerMap = {} :: { [Layer]: true }
local layerStackSource = source(layerStack)

local function getLayerIndex(name: Layer): number?
	return table.find(layerStack, name)
end

local function pushLayerStack(layer: Layer | { Layer }): ()
	if type(layer) == "string" then
		if layerMap[layer] then -- Already enabled
			return
		end

		table.insert(layerStack, layer)
		layerMap[layer] = true
	else
		for i, layerName in layer do
			if layerMap[layerName] then -- Already enabled
				continue
			end

			table.insert(layerStack, layerName)
			layerMap[layerName] = true
		end
	end

	layerStackSource(layerStack)
end

local function popLayerStack(index: number): ()
	while #layerStack >= index do
		local layerName = table.remove(layerStack, index)

		if layerName then
			layerMap[layerName] = nil
		end
	end

	layerStackSource(layerStack)
end

local function clearLayerStack(): ()
	table.clear(layerStack)
	table.clear(layerMap)
	layerStackSource(layerStack)
end

local function getCurrentLayer(): Layer?
	local stack = layerStackSource()
	return stack[#stack]
end

local function isLayerActive(layerName: string): boolean
	return table.find(layerStackSource(), layerName) ~= nil
end

local function beginServerYield(requestName: string, expectedTime: ExpectedServerYieldTime?): ()
	local status = serverYieldStatus()
	status.IsYielding = true
	status.ExpectedServerYieldTime = expectedTime or "Fast"
	status.Reason = requestName
	status.StartTime = workspace:GetServerTimeNow()
	serverYieldStatus(status)
end

local function endServerYield(response: any): ()
	local status = serverYieldStatus()
	status.IsYielding = false
	status.Response = response
	serverYieldStatus(status)
end

Input.InputState.OnInput:Connect(function(input: InputInfo)
	-- Don't accept inputs if the server is yielding us
	if serverYieldStatus().IsYielding then
		return
	end

	if input.State ~= "BEGIN" then
		return
	end

	local layer = layerInputs[input.Name]
	if not layer then
		return
	end

	local layerToCheck: Layer
	if type(layer) == "table" then
		layerToCheck = layer[#layer]
	else
		layerToCheck = layer
	end

	local layerIndex = getLayerIndex(layerToCheck)
	if layerMap[layerToCheck] and layerIndex then -- Pop layer
		popLayerStack(layerIndex)
	else
		pushLayerStack(layer)
	end
end)

RunService.PostSimulation:Connect(function(deltaTime: number)
	local characterEntity = Client.GetOwnedEntityOfClass("Character")

	if not characterEntity then
		characterSource(nil)
	elseif characterEntity ~= characterSource() then
		characterSource(characterEntity :: Character)
	end

	uiUpdateSignal:Fire(deltaTime)
end)

-- TODO: Replace this somehow
while characterSource() == nil do
	task.wait()
end

return {
	UpdateSignal = uiUpdateSignal,
	PushLayer = pushLayerStack,
	PopLayer = popLayerStack,
	ClearLayerStack = clearLayerStack,
	LayerStack = layerStackSource,
	GetCurrentLayer = getCurrentLayer,
	IsLayerActive = isLayerActive,
	LocalCharacter = characterSource :: Source<Character>,
	LoadoutUsed = loadoutUsed,

	IsEditingLoadout = isEditingLoadout,
	BackpackQuery = backpackQuery,

	ServerYieldStatus = serverYieldStatus,
	BeginServerYield = beginServerYield,
	EndServerYield = endServerYield,
}
