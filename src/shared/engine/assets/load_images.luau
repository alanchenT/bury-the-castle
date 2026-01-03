local types = require("./types")
local load_id_module = require("./load_id_module")
local preload_instances = require("./preload_instances")

type RbxAssetId = types.RbxAssetId
type AssetFlatMap<T> = types.AssetFlatMap<T>

export type ImageAsset = load_id_module.IdAsset

local function create_image(asset: ImageAsset): Decal
	local decal = Instance.new("Decal")
	decal.Texture = asset.id

	return decal
end

local load_images = {
	load = load_id_module,
}

function load_images.preload_instances(flat_map: AssetFlatMap<ImageAsset>)
	local preload_array = table.create(4096) :: { Instance }

	for name, asset in flat_map do
		local temp_instance = create_image(asset)
		table.insert(preload_array, temp_instance)
	end

	preload_instances("image", preload_array)
end

return load_images
