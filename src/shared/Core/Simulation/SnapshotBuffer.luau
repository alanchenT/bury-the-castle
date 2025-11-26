local PlayerRecord = require("./PlayerRecord")

export type Snapshot = {
	CreationTime: number,
	Tick: number,
	State: { any },
	Command: PlayerRecord.Command?,
}

type Fields = {
	Snapshots: { Snapshot },
	SnapshotTickMap: { [number]: Snapshot },
}

type Metatable = {
	__index: Metatable,

	Insert: (self: SnapshotBuffer, snapshot: Snapshot) -> (),
	RemoveExpired: (self: SnapshotBuffer) -> (),
	FromTick: (self: SnapshotBuffer, tick: number) -> Snapshot,
	FromTime: (self: SnapshotBuffer, time: number) -> (Snapshot?, Snapshot?),
	Oldest: (self: SnapshotBuffer) -> Snapshot,
	Latest: (self: SnapshotBuffer) -> Snapshot?,
}

export type SnapshotBuffer = setmetatable<Fields, Metatable>

local MAXIMUM_SNAPSHOT_LIFETIME = 1

local SnapshotBuffer = {}
SnapshotBuffer.__index = SnapshotBuffer

function SnapshotBuffer.Insert(self: SnapshotBuffer, snapshot: Snapshot): ()
	table.insert(self.Snapshots, snapshot)
	self.SnapshotTickMap[snapshot.Tick] = snapshot
end

function SnapshotBuffer.RemoveExpired(self: SnapshotBuffer): ()
	local currentTime = workspace:GetServerTimeNow()

	while true do
		local oldestSnapshot = self.Snapshots[1]

		if oldestSnapshot and (currentTime - oldestSnapshot.CreationTime) > MAXIMUM_SNAPSHOT_LIFETIME then
			table.remove(self.Snapshots, 1)
			self.SnapshotTickMap[oldestSnapshot.Tick] = nil
		else
			break
		end
	end
end

function SnapshotBuffer.FromTick(self: SnapshotBuffer, tick: number): Snapshot
	return self.SnapshotTickMap[tick]
end

function SnapshotBuffer.FromTime(self: SnapshotBuffer, time: number): (Snapshot?, Snapshot?)
	local previousSnapshot: Snapshot? = nil
	local nextSnapshot: Snapshot? = nil

	for i = #self.Snapshots - 1, 1, -1 do
		local snapshot = self.Snapshots[i]

		if snapshot and snapshot.CreationTime < time then
			nextSnapshot = self.Snapshots[i + 1]
			previousSnapshot = snapshot
			break
		end
	end

	return previousSnapshot, nextSnapshot
end

function SnapshotBuffer.Oldest(self: SnapshotBuffer): Snapshot
	return self.Snapshots[1]
end

function SnapshotBuffer.Latest(self: SnapshotBuffer): Snapshot?
	return self.Snapshots[#self.Snapshots]
end

local function new(): SnapshotBuffer
	local self = {
		Snapshots = {},
		SnapshotTickMap = {},
	}
	setmetatable(self, SnapshotBuffer)

	return self
end

return {
	new = new,
}
