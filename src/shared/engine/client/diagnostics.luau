local types = require("../types")
local constants = require("../constants")

export type Packet = {
	size: number,
}

local packets = table.create(constants.UPDATE_RATE) :: { Packet }
local total_packet_size = 0

local diagnostics = {
	is_active = false,

	latest_packet_size = -1,
	average_packet_size = -1,
	inbound_rate = 0,

	outbound_rate = 0,
}

function diagnostics.log_packet_size(size: number)
	diagnostics.latest_packet_size = size

	local packet = table.remove(packets, 1)
	if packet then
		total_packet_size -= packet.size
	end

	table.insert(packets, {
		size = size,
	})

	total_packet_size += size
	diagnostics.average_packet_size = total_packet_size / #packets
end

function diagnostics.log_server_snapshot(server_time: number) end

return diagnostics
