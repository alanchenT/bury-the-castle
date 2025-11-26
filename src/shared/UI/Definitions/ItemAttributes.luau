local AssetManager = require("@Shared/Assets/AssetManager")

export type AttributeDefinition = {
	Icon: string,
}

return {
	["Max Damage"] = {
		Icon = AssetManager.GetImageId("attribute_icons/explosion"),
	},

	["Fuse"] = {
		Icon = AssetManager.GetImageId("attribute_icons/timer"),
	},

	["Blast Radius"] = {
		Icon = AssetManager.GetImageId("attribute_icons/radius"),
	},

	["Effect Radius"] = {
		Icon = AssetManager.GetImageId("attribute_icons/radius"),
	},

	["Max Knockback"] = {
		Icon = AssetManager.GetImageId("attribute_icons/knockback"),
	},

	["Health"] = {
		Icon = AssetManager.GetImageId("attribute_icons/health"),
	},
} :: { [string]: AttributeDefinition }
