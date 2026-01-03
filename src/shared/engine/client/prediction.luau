local types = require("../types")
local client_input = require("./client_input")
local snapshot_buffer = require("../snapshot_buffer")
local is_close = require("@utils/is_close")

type Entity = types.Entity
type EntityInternal = types.EntityInternal
type EntityId = types.EntityId
type Tick = types.Tick
type PredictionTable = types.PredictionTable
type CommandId = types.CommandId
type State = types.State
type Command = client_input.Command
type CommandSnapshot = client_input.CommandSnapshot

type EntityPredictionError = {
	path: string,
	predicted: any,
	actual: any,
}

type PredictedSnapshot = snapshot_buffer.BaseSnapshot & {
	state: State,
}

local current_prediction_error: EntityPredictionError? = nil
local prediction_error_actual_state: State? = nil

local predicted_entities = {} :: { [EntityId]: EntityInternal }

-- Unlike all other snapshot buffers, predicted snapshots' associated ticks are command IDs
-- Yes, this is hacky and dumb, but I'm lazy enough already
local predicted_entities_buffer = snapshot_buffer.new()

local latest_applied_command_id: CommandId = 0

local function copy_for_prediction(entity: EntityInternal): { [string]: any }
	local copied_fields = {} :: { [string]: any }

	for field_name, field in entity.prediction_table :: PredictionTable do
		if type(field) == "table" and entity[field_name].class_name then
			copied_fields[field_name] = copy_for_prediction(entity[field_name])
		else
			copied_fields[field_name] = entity[field_name]
		end
	end

	return copied_fields
end

local function copy_predicted_entity(entity: EntityInternal): EntityInternal
	local copy = copy_for_prediction(entity)
	entity.data_table.transformer.transform(copy)
	setmetatable(copy, getmetatable(entity))

	return copy
end

local function get_predicted_state(): State
	local predicted_state = {}

	for entity_id, entity in predicted_entities do
		local copy = copy_predicted_entity(entity)
		predicted_state[entity_id] = copy
	end

	return predicted_state
end

local function log_prediction(command_id: CommandId)
	predicted_entities_buffer:insert({
		creation_time = workspace:GetServerTimeNow(),
		tick = command_id,
		state = get_predicted_state(),
	})

	predicted_entities_buffer:remove_expired()
end

local function update_predicted_entities()
	for entity_id, entity in predicted_entities do
		entity:update()
	end
end

-- Compare the client's entity with the server's entity to determine a mispredict
local function compare_entity_states(predicted: EntityInternal, server_entity: EntityInternal): EntityPredictionError?
	local prediction_table = predicted.prediction_table :: PredictionTable

	for field_name, value in server_entity do
		local predicted_value = predicted[field_name]
		local evaluator = prediction_table[field_name]

		if evaluator == nil then
			continue
		end

		-- Only recurse if there's a nested predicted entity
		if type(value) == "table" and value.class_name and value.prediction_table then
			local prediction_error = compare_entity_states(predicted_value, value)

			if prediction_error then
				prediction_error.path = `{field_name}/{prediction_error.path}`

				return prediction_error
			end
		else
			-- Run custom evaluator
			if type(evaluator) == "function" then
				if evaluator(predicted_value, value) then
					return {
						path = field_name,
						predicted = predicted_value,
						actual = value,
					}
				end
				return nil
			elseif not is_close(predicted_value, value) then -- Default to is_close
				return {
					path = field_name,
					predicted = predicted_value,
					actual = value,
				}
			end
		end
	end

	return nil
end

local function check_mispredict(entity_id: EntityId, server_entity: EntityInternal): boolean
	-- Another entity caused a mispredict
	if current_prediction_error then
		return false
	end

	local snapshot = predicted_entities_buffer:from_tick(latest_applied_command_id) :: PredictedSnapshot
	if not snapshot then
		return false
	end

	local predicted_entity = snapshot.state[entity_id]
	if not predicted_entity then
		return false
	end

	local prediction_error = compare_entity_states(predicted_entity, server_entity)

	if prediction_error then
		warn(`Mispredict: [{entity_id}] {predicted_entity.class_name} @ {prediction_error.path}`)
		warn(`Predicted: {prediction_error.predicted}, Actual: {prediction_error.actual}`)

		current_prediction_error = prediction_error
		return true
	end

	return false
end

local function reconcile_mispredicted_state()
	if not prediction_error_actual_state then
		return
	end

	for entity_id, server_entity in prediction_error_actual_state do
		local predicted = predicted_entities[entity_id]
		if not predicted_entities[entity_id] then
			continue
		end

		predicted.data_table.transformer.reconcile(server_entity, predicted)
	end

	-- Done with it
	prediction_error_actual_state = nil
end

local prediction = {
	predicted_entities = predicted_entities,
}

function prediction.is_predicted(entity_id: EntityId): boolean
	return predicted_entities[entity_id] ~= nil
end

function prediction.insert(entity: Entity)
	predicted_entities[entity.id] = entity :: EntityInternal
end

function prediction.destroy(entity_id: EntityId)
	predicted_entities[entity_id] = nil
end

function prediction.set_latest_applied_command_id(command_id: CommandId)
	latest_applied_command_id = command_id
end

function prediction.verify(server_state: State)
	for entity_id, server_entity in server_state do
		if not predicted_entities[entity_id] then
			continue
		end

		local mispredicted = check_mispredict(entity_id, server_entity)

		if mispredicted then
			prediction_error_actual_state = server_state
			break
		end
	end
end

function prediction.update()
	if not client_input.has_latest_command() then
		return
	end

	local latest_command = client_input.latest_command

	if current_prediction_error then
		current_prediction_error = nil

		reconcile_mispredicted_state()
		log_prediction(latest_applied_command_id)

		-- Resimulate bad predictions
		local next_command_snapshot =
			client_input.command_history_buffer:from_tick(latest_applied_command_id + 1) :: CommandSnapshot?

		while next_command_snapshot do
			-- Trigger all input signal callbacks
			client_input.simulate_command(next_command_snapshot.command)
			-- Call update
			update_predicted_entities()
			-- Overwrite the snapshot buffer state
			log_prediction(next_command_snapshot.tick)

			next_command_snapshot = client_input.command_history_buffer:from_tick(next_command_snapshot.tick + 1)
		end
	end

	client_input.simulate_command(latest_command)
	update_predicted_entities()
	log_prediction(latest_command.id)
end

return prediction
