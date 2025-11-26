type RandomTable = {
	Generator: Random,
	Size: number,
	CurrentIndex: number,
	Values: { number },
}

-- Predefined random tables
local randomTableDefinitions = {
	FragSpread = {
		Size = 65536,
		Seed = 69420,
	},

	SpreadAngle = {
		Size = 65536,
		Seed = 100008,
	},
}

export type RandomTableName = keyof<typeof(randomTableDefinitions)>

type RandomTableDefinition = {
	Size: number,
	Seed: number,
}

local randomTableObjects: { [RandomTableName]: RandomTable } = {}

-- This is dumb (for iteration)
for name, data in randomTableDefinitions :: { [RandomTableName]: never } do
	local size, seed = data.Size, data.Seed

	local generator = Random.new(seed)

	local randomTable = {
		Generator = generator,
		Size = size,
		CurrentIndex = 1,
		Values = table.create(size),
	} :: RandomTable

	table.insert(randomTable.Values, generator:NextNumber())

	randomTableObjects[name] = randomTable
end

local RandomTables = {}

function RandomTables.NextRawNumber(category: RandomTableName): number
	local randomTable = randomTableObjects[category]
	local generatedNumber = randomTable.Values[randomTable.CurrentIndex]

	if generatedNumber == nil then
		generatedNumber = randomTable.Generator:NextNumber()
		randomTable.Values[randomTable.CurrentIndex] = generatedNumber
	end

	local nextIndex = randomTable.CurrentIndex + 1
	if nextIndex > randomTable.Size then
		nextIndex = 1
	end

	randomTable.CurrentIndex = nextIndex

	return generatedNumber
end

function RandomTables.NextNumber(category: RandomTableName, min: number, max: number): number
	local multiplier = RandomTables.NextRawNumber(category)

	return min + (max - min) * multiplier
end

function RandomTables.GetIndex(category: RandomTableName): number
	return randomTableObjects[category].CurrentIndex
end

return RandomTables
