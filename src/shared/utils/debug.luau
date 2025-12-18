local debug = {}

function debug.u16_to_binary(num: number): string
	local bin = ""
	local rem = 0

	while num > 0 do
		rem = num % 2
		bin = rem .. bin
		num = math.floor(num / 2)
	end

	-- Left pad with 0's
	for i = string.len(bin), 16 do
		bin = "0" .. bin
	end

	return bin
end

return debug
