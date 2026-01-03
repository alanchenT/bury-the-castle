export type RbxAssetId = string

export type AssetFlatMap<T> = { [string]: T }
export type AssetTree<T> = { [string]: T | AssetTree<T> }

export type AssetRoot<T> = {
	flat_map: AssetFlatMap<T>,
	tree: AssetTree<T>,
}

return nil
