local charm = require("@pkg/charm")
local fluid = require("@pkg/fluid")

type Atom<T> = charm.Atom<T>

--[=[
	Subscribes to the state of an atom and returns a Fluid source.
	
	@param callback The atom or selector to subscribe to.
	@return The reactive source.
]=]
local function use_atom<State>(callback: Atom<State>): () -> State
	local state = fluid.source(callback())
	local unsubscribe = charm.subscribe(callback :: () -> State, function(value)
		task.spawn(state :: (State) -> State, value)
	end)

	fluid.cleanup(unsubscribe)

	return state
end

return use_atom
