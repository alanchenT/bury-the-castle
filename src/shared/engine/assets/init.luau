local ReplicatedStorage = game:GetService("ReplicatedStorage")

local run_context = require("@shared/run_context")
local load_models = require("@self/load_models")
local load_effects = require("@self/load_effects")
local load_images = require("@self/load_images")
local load_audio = require("@self/load_audio")

export type RbxAssetId = string
export type ModelAsset = load_models.ModelAsset
export type EffectAsset = load_effects.EffectAsset
export type ImageAsset = load_images.ImageAsset

local PATH_TO_INSTANCE_ASSETS = ReplicatedStorage:WaitForChild("assets")
local PATH_TO_MODELS = PATH_TO_INSTANCE_ASSETS:WaitForChild("models") :: Folder
local PATH_TO_EFFECTS = PATH_TO_INSTANCE_ASSETS:WaitForChild("effects") :: Folder

local PATH_TO_MODULE_ASSETS = ReplicatedStorage.shared.assets
local PATH_TO_IMAGES = PATH_TO_MODULE_ASSETS.images
local PATH_TO_AUDIO = PATH_TO_MODULE_ASSETS.audio

local assets = {
	models = load_models(PATH_TO_MODELS),
	effects = load_effects(PATH_TO_EFFECTS),
	images = load_images.load(PATH_TO_IMAGES),
	audio = load_audio.load(PATH_TO_AUDIO),
}

if run_context.IS_CLIENT then
	task.spawn(function()
		load_images.preload_instances(assets.images.flat_map)
		load_audio.preload_instances(assets.audio.flat_map)
	end)
end

function assets.model(path_to_model: string): ModelAsset
	return assets.models.flat_map[path_to_model]
end

function assets.effect(path_to_effect: string): EffectAsset
	return assets.effects.flat_map[path_to_effect]
end

function assets.image(path_to_image: string): ImageAsset
	return assets.images.flat_map[path_to_image]
end

return assets
