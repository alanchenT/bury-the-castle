local assets = require("@engine/assets")

export type PlayerClassDefinition = {
	order: number,
	class_icon: assets.ImageAsset,
	display_name: string,
	description: string,
	flavor_text: string,
}

return {
	demoman = {
		order = 1,
		class_icon = assets.image("class_icons/demoman"),

		display_name = "Demoman",
		description = [[The prime base destroyer. Blow up constructs, people, and everything in between with a variety of bombs and equipment.]],
		flavor_text = [[The making of a Demoman is quite sad: Aspiring youngins who have been shamed for their underdeveloped girl forearms and consequently dedicated all 16 of their waking hours per day to reverse curling realize, come time to leave the gym, they have no real job skills. The job of a Demoman... well, requires a civil engineering degree and 5 years of demolitions experience, but because no one wants to take the job, we're willing to take half measures (and to dispose of resulting half bodies).]],
		roles = {},

		color = Color3.fromRGB(139, 0, 0),
	},

	alchemist = {
		order = 2,
		class_icon = assets.image("class_icons/alchemist"),

		display_name = "Alchemist",
		description = [[Throw potions at people, good and/or bad.]],
		flavor_text = [[By all conformists' accounts, none of this should work. By all Alchemists' accounts, none of this should work. Alchemists have no idea what they're smelling, tasting, touching, or feeling with extrasensory perception. And yet, what do they do? Do they panic? No, they can't really panic. They just do the best they can.]],
		roles = {},

		color = Color3.fromRGB(236, 165, 33),
	},
}
