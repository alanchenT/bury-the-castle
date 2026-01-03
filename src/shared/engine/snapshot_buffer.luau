local types = require("./types")

type Tick = types.Tick

-- Bounded generics would be a godsend
export type BaseSnapshot = {
	creation_time: number,
	tick: Tick,
}

local MAXIMUM_SNAPSHOT_LIFETIME = 1

local snapshot_buffer = {}
snapshot_buffer.__index = snapshot_buffer

export type Identity = setmetatable<{
	snapshots: { BaseSnapshot },
	snapshot_tick_map: { [Tick]: BaseSnapshot },
}, typeof(snapshot_buffer)>

function snapshot_buffer.new(): Identity
	local self = {
		snapshots = {},
		snapshot_tick_map = {},
	}
	setmetatable(self, snapshot_buffer)

	return self
end

function snapshot_buffer.insert(self: Identity, snapshot: BaseSnapshot): ()
	if self.snapshot_tick_map[snapshot.tick] == nil then
		table.insert(self.snapshots, snapshot)
	end

	self.snapshot_tick_map[snapshot.tick] = snapshot
end

function snapshot_buffer.remove_expired(self: Identity): ()
	local current_time = workspace:GetServerTimeNow()

	while true do
		local oldest_snapshot = self.snapshots[1]

		if oldest_snapshot and (current_time - oldest_snapshot.creation_time) > MAXIMUM_SNAPSHOT_LIFETIME then
			table.remove(self.snapshots, 1)
			self.snapshot_tick_map[oldest_snapshot.tick] = nil
		else
			break
		end
	end
end

function snapshot_buffer.from_tick(self: Identity, tick: number): BaseSnapshot
	return self.snapshot_tick_map[tick]
end

function snapshot_buffer.from_time(self: Identity, time: number): (BaseSnapshot?, BaseSnapshot?)
	local previous_snapshot: BaseSnapshot? = nil
	local next_snapshot: BaseSnapshot? = nil

	for i = #self.snapshots - 1, 1, -1 do
		local snapshot = self.snapshots[i]

		if snapshot and snapshot.creation_time < time then
			next_snapshot = self.snapshots[i + 1]
			previous_snapshot = snapshot
			break
		end
	end

	return previous_snapshot, next_snapshot
end

function snapshot_buffer.oldest(self: Identity): BaseSnapshot
	return self.snapshots[1]
end

function snapshot_buffer.latest(self: Identity): BaseSnapshot?
	return self.snapshots[#self.snapshots]
end

return snapshot_buffer
