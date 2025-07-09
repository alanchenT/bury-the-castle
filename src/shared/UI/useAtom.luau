local Charm = require("@Packages/Charm")
local Fluid = require("@Packages/Fluid")

--[=[
	Subscribes to the state of an atom and returns a Fluid source.
	
	@param callback The atom or selector to subscribe to.
	@return The reactive source.
]=]
local function useAtom<State>(callback: () -> State): () -> State
	local state = Fluid.source(callback())
	local unsubscribe = Charm.subscribe(callback, function(value)
		task.spawn(state :: (State) -> State, value)
	end)

	Fluid.cleanup(unsubscribe)

	return state
end

return useAtom
