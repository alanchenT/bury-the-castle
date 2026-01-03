local ContentProvider = game:GetService("ContentProvider")

local function preload_instances(asset_type: string, preload_array: { Instance })
	local successful_loads = 0

	local start_time = os.clock()

	ContentProvider:PreloadAsync(
		preload_array,
		function(asset_id: number, fetch_status: Enum.AssetFetchStatus)
			if fetch_status == Enum.AssetFetchStatus.Success then
				successful_loads += 1
			end
		end :: any
	)

	local time_string = string.format("%.2f", os.clock() - start_time)

	local failed_loads_string = if successful_loads < #preload_array
		then `BUT {#preload_array - successful_loads} failed to load properly`
		else ""

	print(
		`[Asset Preloading]: Finished preloading {#preload_array} {asset_type}(s) in {time_string} seconds {failed_loads_string}`
	)

	for i, temp_instance in preload_array do
		temp_instance:Destroy()
	end
end

return preload_instances
