local NETWORKED_ENTITY_ID_BITS = 14

return table.freeze({
	UPDATE_REMOTE_NAME = "update",
	COMMAND_REMOTE_NAME = "command",
	HANDSHAKE_REMOTE_NAME = "handshake",
	EFFECTS_REMOTE_NAME = "effects",
	REMOTE_FOLDER_NAME = "engine_remotes",

	-- Server tick rate
	UPDATE_RATE = 60,
	DELTA_TIME = 1 / 60,

	-- Default rate for sending updates to players
	NETWORK_UPDATE_RATE = 20,
	NETWORK_DELTA_TIME = 1 / 20,

	INTERPOLATION_DELAY = 1 / 20,

	-- TODO: WTF is this???
	RESYNC_THRESHOLD = 3 / 60,

	FULL_SNAPSHOT_HEADER_ID = 1,
	DELTA_SNAPSHOT_HEADER_ID = 0,

	-- Entity IDs start from 1
	MAX_NETWORKED_ENTITIES = 2 ^ NETWORKED_ENTITY_ID_BITS,

	-- Signals creation of new entity at the net index. Followed by a full snapshot
	NEW_ENTITY_MASK = bit32.lshift(0b01, NETWORKED_ENTITY_ID_BITS),

	-- Signals deletion of the entity at the net index.
	DELETE_ENTITY_MASK = bit32.lshift(0b10, NETWORKED_ENTITY_ID_BITS),

	-- Entity modification. Followed by delta snapshot
	DELTA_ENTITY_MASK = bit32.lshift(0b00, NETWORKED_ENTITY_ID_BITS), -- Or just 0

	-- Complete entity. Sent if the client is lagging so badly that we can't generate deltas off their last acknowledged update tick
	FULL_ENTITY_MASK = bit32.lshift(0b11, NETWORKED_ENTITY_ID_BITS),

	INVALID_ENTITY_ID = 0,
	INVALID_PLAYER_ID = 0,
})
