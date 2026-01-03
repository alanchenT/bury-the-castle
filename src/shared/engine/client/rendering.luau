local RunService = game:GetService("RunService")

local constants = require("../constants")
local world = require("../world")
local world_model = require("../world_model")
local client_input = require("./client_input")

type WorldModel = world_model.Identity

local bulk_move_primary_parts = table.create(1024) :: { BasePart }
local bulk_move_cframes = table.create(1024) :: { CFrame }

local unloading_models = {} :: { WorldModel }

RunService.PreRender:Connect(function(delta_time)
	if not client_input.has_latest_command() then
		return
	end

	local time_to_render = workspace:GetServerTimeNow() - constants.INTERPOLATION_DELAY - constants.NETWORK_DELTA_TIME

	local from_snapshot, to_snapshot = world.networked_entity_snapshots:from_time(time_to_render)

	if from_snapshot == nil or to_snapshot == nil then
		return
	end

	local alpha = math.clamp(
		(time_to_render - from_snapshot.creation_time) / (to_snapshot.creation_time - from_snapshot.creation_time),
		0,
		1
	)

	for world_model_id, model in world_model.registry do
		if world.tick > model.deadline then
			table.insert(unloading_models, model)
		elseif not model.is_simulated and model.should_interpolate then
			model:articulate_interpolated(from_snapshot.tick, to_snapshot.tick, alpha)
		end
	end

	for i, model in unloading_models do
		model:destroy()
	end

	table.clear(unloading_models)
end)

local rendering = {}

return rendering
