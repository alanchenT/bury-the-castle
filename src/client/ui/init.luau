local engine = require("@engine")

local fluid = require("@pkg/fluid")
local source = fluid.source

type Source<T> = fluid.Source<T>

export type Layer =
	"main_menu"
	| "backpack"
	| "hud"
	| "loadouts"
	| "class_selection"
	| "team_selection"
	| "shop"
	| "settings"
	| "play"

local layer_inputs = {
	m = "main_menu",
	n = { "main_menu", "backpack" },
	l = { "main_menu", "loadouts" },
	comma = { "main_menu", "class_selection" },
} :: { [engine.Input]: Layer | { Layer } }

local layer_stack = {} :: { Layer }
local layer_map = {} :: { [Layer]: true }
local layer_stack_source = source(layer_stack)

local function get_layer_index(name: Layer): number?
	return table.find(layer_stack, name)
end

local function push_layer_stack(layer: Layer | { Layer })
	if type(layer) == "string" then
		if layer_map[layer] then -- Already enabled
			return
		end

		table.insert(layer_stack, layer)
		layer_map[layer] = true
	else
		for i, layer_name in layer do
			if layer_map[layer_name] then -- Already enabled
				continue
			end

			table.insert(layer_stack, layer_name)
			layer_map[layer_name] = true
		end
	end

	layer_stack_source(layer_stack)
end

local function pop_layer_stack_by_index(index: number)
	while #layer_stack >= index do
		local layer_name = table.remove(layer_stack, index)

		if layer_name then
			layer_map[layer_name] = nil
		end
	end

	layer_stack_source(layer_stack)
end

local function pop_layer_stack(name: Layer)
	while #layer_stack > 0 do
		local layer_name = table.remove(layer_stack, #layer_stack)

		if layer_name then
			layer_map[layer_name] = nil
		end

		if layer_name == name then
			break
		end
	end

	layer_stack_source(layer_stack)
end

engine.local_input_state.on_input:connect(function(event)
	if event.state ~= "pressed" then
		return
	end

	local layer = layer_inputs[event.name]
	if not layer then
		return
	end

	local layer_to_check: Layer
	if type(layer) == "table" then
		layer_to_check = layer[#layer]
	else
		layer_to_check = layer
	end

	local layer_index = get_layer_index(layer_to_check)
	if layer_map[layer_to_check] and layer_index then -- Pop layer
		pop_layer_stack_by_index(layer_index)
	else
		push_layer_stack(layer)
	end
end)

local ui = {
	get_layer_index = get_layer_index,
	pop_layer_stack = pop_layer_stack,
	push_layer_stack = push_layer_stack,
}

function ui.clear_layer_stack()
	table.clear(layer_stack)
	table.clear(layer_map)
	layer_stack_source(layer_stack)
end

function ui.current_layer(): Layer?
	local stack = layer_stack_source()
	return stack[#stack]
end

function ui.layer_count(): number
	return #layer_stack_source()
end

function ui.is_layer_active(layer_name: Layer): boolean
	return table.find(layer_stack_source(), layer_name) ~= nil
end

return ui
