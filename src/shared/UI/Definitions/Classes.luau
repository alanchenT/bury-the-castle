local AssetManager = require("@Shared/Assets/AssetManager")

export type ClassDefinition = {
	Order: number,
	ClassIcon: string,
	DisplayName: string,
	Description: string,
}

return {
	Demoman = {
		Order = 1,
		ClassIcon = AssetManager.GetImageId("class_icons/demoman"),
		DisplayName = "Demoman",

		Description = [[]],
	},

	Alchemist = {
		Order = 2,
		ClassIcon = AssetManager.GetImageId("class_icons/alchemist"),
		DisplayName = "Alchemist",

		Description = [[]],
	},
}
