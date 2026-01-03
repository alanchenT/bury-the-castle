--[[
    Game events
]]
local damage_event = require("@self/damage_event")

export type DamageEventResults = damage_event.DamageEventResults
export type DamageEvent = damage_event.DamageEvent
export type DamageEventParams = damage_event.DamageEventParams

local events = {}

function events.damage(event_params: DamageEventParams | DamageEvent): DamageEventResults?
	local results: DamageEventResults?
	local event: DamageEvent

	if getmetatable(event_params) == nil then
		event = damage_event.new(event_params)
		results = event:deal_damage()
	else
		results = event.results
	end

	if not results then
		return nil
	end

	return results
end

return events
