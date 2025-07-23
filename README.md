# bury-the-castle
Nice song, Paramore.

## Notes
- Fluid: edits in spring (add spring setter source) and init (export for_values and for_keys as values and indexes)

```luau
type SpringSettings<T> = ({
	position: T?,
	velocity: T?,
	impulse: T?,
}) -> ()

function spring_file.create<T>(input: types.UsedAs<T>, speed: number, damping: number): (T, SpringSettings<T>)
	-- initialize spring state early so we can reference it in the effect for the output node
	local spring_state: SpringState

	local function on_update()
		local input_as_value = read(input)

		local datatype, array = pack_type(input_as_value)
		assert(datatype == spring_state.datatype, "Can't switch the data types of a spring")

		spring_state.target = array

		return nil
	end

	local output = graph.create_source_node(read(input))

	local call = graph.evaluate_node(output)
	assert(call.success)

	local starting_value_string, starting_value = pack_type(call.value :: any)

	spring_state = {
		position = starting_value,
		velocity = table.create(#starting_value, 0),
		target = starting_value,

		elements = #starting_value,
		datatype = starting_value_string,

		speed = speed,
		damping = damping,

		unpacked_value = call.value :: any,
	}

	-- need luau feature: bounded generics
	active_springs[spring_state] = output :: any

	-- set up the dependency
	local input_node = graph.create_reactive_node(graph.assert_stable_parent(), on_update, "deferred", read(input))

	graph.evaluate_node(input_node)

	local config: SpringSettings<T> = function(p)
		local x = p.position
		local v = p.velocity
		local dv = p.impulse

		if x then
			local _, pos = pack_type(x :: any)
			spring_state.position = pos
		end

		if v then
			local _, vel = pack_type(v :: any)
			for i = 1, #starting_value do
				spring_state.velocity[i] = vel[i]
			end
		end

		if dv then
			local _, delta_vel = pack_type(dv :: any)
			for i = 1, #starting_value do
				spring_state.velocity[i] += delta_vel[i]
			end
		end

		active_springs[spring_state] = output :: any
	end

	return function()
		graph.push_dependency(output)
		return output.cached_value
	end, config
end
```

## TODO
