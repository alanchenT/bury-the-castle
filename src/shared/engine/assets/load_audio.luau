local types = require("./types")
local load_id_module = require("./load_id_module")
local preload_instances = require("./preload_instances")

type RbxAssetId = types.RbxAssetId
type AssetFlatMap<T> = types.AssetFlatMap<T>

export type AudioAsset = load_id_module.IdAsset

local function create_audio(asset: AudioAsset): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = asset.id

	return sound
end

local load_audio = {
	load = load_id_module,
}

function load_audio.preload_instances(flat_map: AssetFlatMap<AudioAsset>)
	local preload_array = table.create(4096) :: { Instance }

	for name, asset in flat_map do
		local temp_instance = create_audio(asset)
		table.insert(preload_array, temp_instance)
	end

	preload_instances("sound", preload_array)
end

return load_audio
