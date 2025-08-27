local AssetManager = require("@Shared/Assets/AssetManager")

export type ClassDefinition = {
	Order: number,
	ClassIcon: string,
	DisplayName: string,
	Description: string,
	FlavorText: string,
}

return {
	Demoman = {
		Order = 1,
		ClassIcon = AssetManager.GetImageId("class_icons/demoman"),
		DisplayName = "Demoman",

		Description = [[The prime base destroyer. Blow up constructs, people, and everything in between with a variety of bombs and equipment.]],
		FlavorText = [[The making of a Demoman is quite sad: Aspiring youngins who have been shamed for their underdeveloped girl forearms and consequently dedicated all 16 of their waking hours per day to reverse curling realize, come time to leave the gym, they have no real job skills. The job of a Demoman... well, requires a civil engineering degree and 5 years of demolitions experience, but because no one wants to take the job, we're willing to take half measures (and to dispose of resulting half bodies).]],
		Roles = {},

		Color = Color3.fromRGB(139, 0, 0),
	},

	Alchemist = {
		Order = 2,
		ClassIcon = AssetManager.GetImageId("class_icons/alchemist"),
		DisplayName = "Alchemist",

		Description = [[Throw potions at people, good and/or bad.]],
		FlavorText = [[By all conformists' accounts, none of this should work. By all Alchemists' accounts, none of this should work. Alchemists have no idea what they're smelling, tasting, touching, or feeling with extrasensory perception. And yet, what do they do? Do they panic? No, not really. They just do the best they can.]],
		Roles = {},

		Color = Color3.fromRGB(236, 165, 33),
	},
}
