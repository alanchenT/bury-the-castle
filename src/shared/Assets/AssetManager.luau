--[[
	Asset paths are in snake_case:
	"path/to/asset"
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")

local RunContext = require("@Shared/RunContext")
local Globals = require("@Shared/Globals")
local Animations = require("./Animations") :: RawAssetList
local Audio = require("./Audio") :: RawAssetList
local Images = require("./Images") :: RawAssetList

-- For initializing models
local Models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models") :: Folder

type RawAssetEntry = {
	Id: number,
}

type RawAssetList = {
	[string]: RawAssetList | RawAssetEntry,
}

type AssetType = "Animation" | "Audio" | "Image"

type AssetDirectory = {
	FlattenedIdMap: { [string]: string },
	List: AssetList,
	RawList: RawAssetList,
}

type AssetList = {
	[string]: AssetList | AssetEntry,
}

-- With the rbxassetid prefix
type AssetEntry = {
	Id: string,
}

local FAR_AWAY_CFRAME = CFrame.new(Globals.MODEL_INIT_HEIGHT, Globals.MODEL_INIT_HEIGHT, Globals.MODEL_INIT_HEIGHT)
local RBX_ASSET_ID_PREFIX = "rbxassetid://"
local PATH_SEPARATOR = "/"

local assets: { [AssetType]: AssetDirectory } = {
	Animation = {
		FlattenedIdMap = {},
		List = {},
		RawList = Animations,
	},
	Audio = {
		FlattenedIdMap = {},
		List = {},
		RawList = Audio,
	},
	Image = {
		FlattenedIdMap = {},
		List = {},
		RawList = Images,
	},
}

local models: { [string]: Model } = {}

-- We only precache Animation instances
local animationInstances: { [string]: Animation } = {}
local reverseAnimationIds: { [number]: string } = {}
local animationKeyframeMarkers: { [string]: { [string]: number } } = {}

local function toRbxAssetId(id: number): string
	return RBX_ASSET_ID_PREFIX .. tostring(id)
end

local function createAnimation(path: string, id: string): Animation
	local animation = Instance.new("Animation")
	animation.Name = path
	animation.AnimationId = id

	return animation
end

local function createAudio(id: string): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = id

	return sound
end

local function createImage(id: string): Decal
	local decal = Instance.new("Decal")
	decal.Texture = id

	return decal
end

local function getKeyframeMarkers(animationId: string): { [string]: number }
	local markerTimes: { [string]: number } = {}

	local keyframeSequence = KeyframeSequenceProvider:GetKeyframeSequenceAsync(animationId) :: KeyframeSequence
	local keyframeArray = keyframeSequence:GetKeyframes() :: { Keyframe }

	for i, keyframe in keyframeArray do
		local markerList = keyframe:GetMarkers() :: { KeyframeMarker }

		for j, marker in markerList do
			markerTimes[marker.Name] = keyframe.Time
		end
	end

	return markerTimes
end

local function convertRawAssetList(assetType: AssetType): ()
	local loadToTable = assets[assetType].List
	local rawAssetsList = assets[assetType].RawList

	local function recurse(currentAssetList: RawAssetList, tbl: any): ()
		for key, subList in currentAssetList do
			if type(subList) ~= "table" then
				return
			end

			if type(subList.Id) == "number" then
				tbl[key] = { Id = toRbxAssetId(subList.Id) }
			else
				tbl[key] = {}
				recurse(subList, tbl[key])
			end
		end
	end

	recurse(rawAssetsList, loadToTable)
end

local function loadFlattenedIdMap(assetType: AssetType): ()
	local loadToTable = assets[assetType].FlattenedIdMap
	local rawAssetsList = assets[assetType].RawList

	local function recurse(currentAssetList: RawAssetList, pathTable: { string }): ()
		for key, subList in currentAssetList do
			if type(subList) ~= "table" then
				return
			end

			local newPath = table.clone(pathTable)
			table.insert(newPath, key)

			if type(subList.Id) ~= "number" then
				recurse(subList, table.clone(newPath))
			else
				loadToTable[table.concat(newPath, PATH_SEPARATOR)] = toRbxAssetId(subList.Id)
			end
		end
	end

	recurse(rawAssetsList, {})
end

local function load(assetType: AssetType): ()
	convertRawAssetList(assetType)
	loadFlattenedIdMap(assetType)
end

-- TODO: Add PreloadAsync callback function. Why the hell isn't it typed properly???
-- Dumb cast
local function preload(assetType: AssetType, instances: any?): ()
	local preloadArray = table.create(4096) :: { Instance }

	if instances ~= nil then -- Don't destroy the instances (only for animations because we have to cache them)
		for name, instance in instances do
			table.insert(preloadArray, instance)
		end

		ContentProvider:PreloadAsync(preloadArray)
	else
		local flattenedIdMap = assets[assetType].FlattenedIdMap

		for assetName, id in flattenedIdMap do
			local tempInstance: Instance
			if assetType == "Animation" then
				tempInstance = createAnimation(assetName, id)
			elseif assetType == "Audio" then
				tempInstance = createAudio(id)
			elseif assetType == "Image" then
				tempInstance = createImage(id)
			end

			table.insert(preloadArray, tempInstance)
		end

		if RunContext.IsClient then
			ContentProvider:PreloadAsync(preloadArray)
		end

		for i, tempInstance in preloadArray do
			tempInstance:Destroy()
		end
	end
end

local function loadAnimationKeyframeMarkerNamesAsync(): ()
	local assetType: AssetType = "Animation"
	for path, id in assets[assetType].FlattenedIdMap do
		animationKeyframeMarkers[path] = getKeyframeMarkers(id)
	end
end

local function init(): ()
	-- Models are in ReplicatedStorage/Assets/Models
	for i, model in Models:GetDescendants() do
		if not model:IsA("Model") then
			continue
		end

		local currentOrientation = model:GetPivot().Rotation
		model:PivotTo(FAR_AWAY_CFRAME * currentOrientation)

		models[model.Name] = model
	end

	local startTime = os.clock()

	load("Animation")
	load("Audio")
	load("Image")

	-- Animation keyframes done asynchronously
	task.spawn(loadAnimationKeyframeMarkerNamesAsync)

	-- This is dumb
	for path, id in assets.Animation.FlattenedIdMap :: { [string]: any } do
		animationInstances[path] = createAnimation(path, id)
		reverseAnimationIds[id] = path
	end

	preload("Animation", animationInstances)
	preload("Audio")
	preload("Image")

	if RunContext.IsClient then
		print(`[AssetManager]: Loaded all assets in {os.clock() - startTime} seconds`)
	end
end

local function getId(assetType: AssetType, path: string): string
	return assets[assetType].FlattenedIdMap[path]
end

init()

local AssetManager = {}

function AssetManager.GetAnimationId(path: string): string
	local id = getId("Animation", path)
	assert(id, `Animation "{path}" does not exist`)

	return id
end

function AssetManager.GetAnimationPath(id: number): string
	return reverseAnimationIds[id]
end

function AssetManager.GetAnimation(path: string): Animation
	assert(animationInstances[path], `Animation "{path}" does not exist`)
	return animationInstances[path]
end

function AssetManager.GetAnimationKeyframeMarkers(path: string): { [string]: number }?
	return animationKeyframeMarkers[path]
end

function AssetManager.GetAudioId(path: string): string
	local id = getId("Audio", path)
	assert(id, `Audio "{path}" does not exist`)

	return id
end

function AssetManager.GetImageId(path: string): string
	local id = getId("Image", path)
	assert(id, `Image "{path}" does not exist`)

	return id
end

function AssetManager.GetModel(name: string): Model
	return models[name]
end

return AssetManager
