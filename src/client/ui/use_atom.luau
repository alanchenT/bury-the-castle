local charm = require("@pkg/charm")
local fluid = require("@pkg/fluid")

--[=[
	Subscribes to the state of an atom and returns a Fluid source.
	
	@param callback The atom or selector to subscribe to.
	@return The reactive source.
]=]
local function use_atom<State>(callback: () -> State): () -> State
	local state = fluid.source(callback())
	local unsubscribe = charm.subscribe(callback, function(value)
		task.spawn(state :: (State) -> State, value)
	end)

	fluid.cleanup(unsubscribe)

	return state
end

return use_atom
