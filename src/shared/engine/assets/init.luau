local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type RbxAssetId = string

type AssetTree<T> = { [string]: T | AssetTree<T> }

type AssetRoot<T> = {
	flat_map: { [string]: T },
	tree: AssetTree<T>,
}

type ModelAsset = {
	instance: Model,
	extents_size: Vector3,
}

local PATH_TO_ASSETS = ReplicatedStorage:WaitForChild("assets")

local PATH_TO_MODELS = PATH_TO_ASSETS:WaitForChild("models") :: Folder

local function load_models(): AssetRoot<ModelAsset>
	local flat_map = {} :: { [string]: ModelAsset }
	local function populate_flat_map(folder: Folder, current_path: { string })
		for i, instance in folder:GetChildren() do
			if instance.ClassName ~= "Model" and instance.ClassName ~= "Folder" then
				return
			end

			local new_path = table.clone(current_path)
			table.insert(new_path, instance.Name)

			if instance:IsA("Folder") then
				populate_flat_map(instance, table.clone(new_path))
			elseif instance:IsA("Model") then
				flat_map[table.concat(new_path, "/")] =
					{ instance = instance, extents_size = instance:GetExtentsSize() }
			end
		end
	end
	populate_flat_map(PATH_TO_MODELS, {})

	local tree = {}
	local function populate_tree(folder: Folder, current_tree: AssetTree<ModelAsset>)
		for i, instance in folder:GetChildren() do
			if instance.ClassName ~= "Model" and instance.ClassName ~= "Folder" then
				return
			end

			if instance:IsA("Folder") then
				current_tree[instance.Name] = {}
				populate_tree(instance, current_tree[instance.Name] :: AssetTree<ModelAsset>)
			elseif instance:IsA("Model") then
				current_tree[instance.Name] = {
					instance = instance,
					extents_size = instance:GetExtentsSize(),
				}
			end
		end
	end
	populate_tree(PATH_TO_MODELS, tree)

	return {
		flat_map = flat_map,
		tree = tree,
	}
end

type EffectAsset = { [string]: Instance }

local PATH_TO_EFFECTS = PATH_TO_ASSETS:WaitForChild("effects") :: Folder

local function load_effects()
	local flat_map = {} :: { [string]: EffectAsset }
	local function populate_flat_map(folder: Folder, current_path: { string })
		local new_path = table.clone(current_path)
		local path_name = table.concat(new_path, "/")

		local effect_components = {}

		for i, instance in folder:GetChildren() do
			if instance:IsA("Folder") then
				local next_path = table.clone(new_path)
				table.insert(next_path, instance.Name)
				populate_flat_map(instance, next_path)
			else
				effect_components[instance.Name] = instance
			end
		end

		if next(effect_components) then
			flat_map[path_name] = effect_components
		end
	end
	populate_flat_map(PATH_TO_EFFECTS, {})

	local tree = {}
	local function populate_tree(folder: Folder, current_tree: AssetTree<EffectAsset>)
		for i, instance in folder:GetChildren() do
			if instance:IsA("Folder") then
				current_tree[instance.Name] = {}
				populate_tree(instance, current_tree[instance.Name] :: AssetTree<EffectAsset>)
			else
				current_tree[instance.Name] = instance
			end
		end
	end
	populate_tree(PATH_TO_EFFECTS, tree, tree)

	return {
		flat_map = flat_map,
		tree = tree,
	}
end

local assets = {
	models = load_models(),
	effects = load_effects(),
}

function assets.model(path_to_model: string): ModelAsset
	return assets.models.flat_map[path_to_model]
end

function assets.effect(path_to_effect: string): EffectAsset
	return assets.effects.flat_map[path_to_effect]
end

return assets
