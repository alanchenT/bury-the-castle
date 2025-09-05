--!nonstrict

local Types = require("@Types")
local AssetManager = require("@Shared/Assets/AssetManager")
local Styles = require("@UI/Styles")
local Items = require("@UI/Definitions/Items")
local ItemQualities = require("@UI/Definitions/ItemQualities")
local ItemSchema = require("@Shared/Items/ItemSchema")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")

local inputLabel = require("./InputLabel")

local create = Fluid.create
local derive = Fluid.derive
local effect = Fluid.effect
local source = Fluid.source

type Source<T> = Fluid.Source<T>
type ItemEntry = Types.ItemEntry
type Input = Types.Input

local UNKNOWN_BACKPACK_ICON = AssetManager.GetImageId("backpack_item_icons/unknown")
local BASE_STROKE_THICKNESS = 4
local STROKE_THICKNESS_HOVER_MULTIPLIER = 2

-- Filter out empty tables and nil
local function isValid(value: any?): boolean
	if value == nil then
		return false
	end

	if not next(value) then
		return false
	end

	return true
end

-- TODO: Better way to do this...
local function extract(value: any?): ItemEntry?
	if value and not next(value) then
		return nil
	end

	return value
end

return function(
	properties: {
		Item: Source<ItemEntry?>, -- A valid item entry, empty table, or nil (very stupid, yeah)
		Visible: Source<boolean>?,
		HoverSource: Source<ItemEntry?>?,
		SelectedSource: Source<ItemEntry?>?,
		Size: Source<UDim2>?,
		Position: Source<UDim2>?,
		ShowItemName: Source<boolean>?,
		Input: Input?,
		Activated: () -> ()?,
	}
)
	local strokeColor = derive(function()
		local entry = properties.Item()

		if isValid(entry) then
			return ItemQualities.GetQualityColor(entry.Quality) or Styles.Colors.DarkGray2
		end

		return Styles.Colors.DarkGray2
	end)

	local isHovering = source(false)
	local setHovering = properties.HoverSource
	local setSelected = properties.SelectedSource

	local itemName = source("")
	local imageId = source("")

	local strokeThickness = source(BASE_STROKE_THICKNESS)

	effect(function()
		if properties.Visible and not properties.Visible() then
			isHovering(false)

			if setSelected then
				setSelected(nil)
			end

			return
		end

		if isHovering() or (setSelected and isValid(properties.Item()) and setSelected() == properties.Item()) then
			strokeThickness(STROKE_THICKNESS_HOVER_MULTIPLIER * BASE_STROKE_THICKNESS)
			return
		end

		strokeThickness(BASE_STROKE_THICKNESS)
	end)

	effect(function()
		local entry = properties.Item()
		if not isValid(entry) then
			itemName("")
			imageId("")
			return
		end

		local name = entry.Item
		local definition = Items[name]

		itemName(definition.DisplayName)

		if definition.BackpackIcon and string.len(definition.BackpackIcon) > 0 then
			imageId(definition.BackpackIcon)
		else
			imageId(UNKNOWN_BACKPACK_ICON)
		end
	end)

	return create("ImageButton")({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.Size,
		Position = properties.Position,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		BackgroundColor3 = Styles.Colors.DarkGray,

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 10)),
		}),

		create("UIStroke")({
			Thickness = usePx(strokeThickness),
			Color = strokeColor,
		}),

		create("ImageLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.75, 0.75),
			BackgroundTransparency = 1,
			Image = imageId,
			ScaleType = Enum.ScaleType.Fit,
		}),

		-- Item name
		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.85),
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(0.95, 0.25),
			BackgroundTransparency = 1,
			Visible = properties.ShowItemName or false,

			FontFace = Styles.Fonts.NormalBold,
			Text = itemName,
			TextSize = usePx(16),
			TextWrapped = true,
			TextColor3 = strokeColor,
			TextXAlignment = Enum.TextXAlignment.Center,
		}),

		if properties.Input
			then inputLabel({
				Input = properties.Input,
				BackgroundColor = Styles.Colors.Gray,
				Position = usePx(UDim2.fromOffset(12, 12)),
				Size = usePx(UDim2.fromOffset(36, 36)),
			})
			else nil,

		MouseEnter = function()
			isHovering(true)

			if setHovering then
				setHovering(extract(properties.Item()))
			end
		end,

		MouseLeave = function()
			isHovering(false)

			if setHovering then
				setHovering(nil)
			end
		end,

		MouseButton1Click = function()
			if not setSelected then
				return
			end

			local entry = extract(properties.Item())
			if setSelected() == entry then -- Deselect
				setSelected(nil)
			else
				setSelected(entry)
			end
		end,

		Activated = properties.Activated,
	})
end
