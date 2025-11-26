--!nonstrict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Character = require("@Shared/Character/Character")
local Styles = require("@UI/Styles")
local Main = require("@UI/Main")
local ItemSchema = require("@Shared/Items/ItemSchema")
local Input = require("@Client/Input")

local modelViewport = require("./ModelViewport")
local progressBar = require("./ProgressBar")

local Fluid = require("@Packages/Fluid")
local usePx = require("@UI/usePx")
local create = Fluid.create
local source = Fluid.source
local effect = Fluid.effect
local derive = Fluid.derive

local Assets = ReplicatedStorage:WaitForChild("Assets") :: Folder

type Source<T> = Fluid.Source<T>
type Character = Character.Character

export type Properties = {
	Size: UDim2?,
	LayoutOrder: number,
	ItemName: Source<string>,
	SlotName: string,
}

local IN_FRONT = 10

return function(properties: Properties)
	local itemModelSource = source(nil)
	local isVisible = source(true)

	local itemCount = source(0)
	local slotInput = source("")
	local percentageRestored = source(0)

	effect(function()
		local itemDefinition = ItemSchema.Definitions[properties.ItemName()]

		if not itemDefinition then
			isVisible(false)
			return
		end

		local worldModelDefinition = itemDefinition.WorldModel

		-- This is a passive item
		if not worldModelDefinition or (itemDefinition.Tags and itemDefinition.Tags.AlwaysActive) then
			isVisible(false)
			return
		end

		isVisible(true)

		local itemModel = Assets:FindFirstChild(worldModelDefinition.Name, true) :: Model

		local itemModelClone = itemModel:Clone()
		itemModelSource(itemModelClone)
	end)

	local getItemCount = derive(function()
		return tostring(itemCount())
	end)

	Main.UpdateSignal:Connect(function()
		local character = Main.LocalCharacter()
		if not character then
			return
		end

		local slot = character.Inventory.Slots[properties.SlotName]
		if not slot then
			return
		end

		slotInput(slot.Input)

		local item = slot.Item
		if not item then
			return
		end

		if item.Values.Count then
			itemCount(item.Values.Count)
		end

		local cooldownTimer = item:GetTimer("Cooldown")
		if cooldownTimer then
			if cooldownTimer.IsActive then
				percentageRestored(
					math.clamp(
						(workspace:GetServerTimeNow() - cooldownTimer.StartTime)
							/ (cooldownTimer.EndTime - cooldownTimer.StartTime),
						0,
						1
					)
				)
			else
				percentageRestored(1)
			end
		end
	end)

	return create("Frame")({
		Name = properties.ItemName,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = properties.Size or usePx(UDim2.fromOffset(75, 75)),
		LayoutOrder = properties.LayoutOrder,
		BackgroundColor3 = Styles.Colors.LightGray,
		BackgroundTransparency = 1,
		Visible = isVisible,

		create("UIStroke")({
			Thickness = usePx(8),
			Color = Styles.Colors.DarkGray,
		}),

		create("UICorner")({
			CornerRadius = usePx(UDim.new(0, 10)),
		}),

		progressBar({
			Progress = percentageRestored,
			BackgroundColor3 = Styles.Colors.White,
			BackgroundTransparency = 0.5,
			Type = "VERTICAL",

			BarProperties = {
				create("UICorner")({
					CornerRadius = usePx(UDim.new(0, 10)),
				}),
			},
		}),

		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(1, 0.9),
			Size = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = IN_FRONT,

			Text = getItemCount,

			FontFace = Styles.Fonts.NormalBold,
			TextScaled = true,
			TextColor3 = Styles.Colors.White,

			create("UIStroke")({
				Thickness = usePx(4),
			}),
		}),

		create("TextLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0, 0.1),
			Size = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 0,
			BackgroundColor3 = Styles.Colors.LightGray,
			ZIndex = IN_FRONT,

			Text = slotInput,

			FontFace = Styles.Fonts.NormalBold,
			TextScaled = true,
			TextColor3 = Styles.Colors.White,

			create("UIStroke")({
				Thickness = usePx(4),
			}),

			create("UICorner")({
				CornerRadius = UDim.new(0.75, 0),
			}),

			create("UIPadding")({
				PaddingBottom = UDim.new(0.1, 0),
				PaddingLeft = UDim.new(0.1, 0),
				PaddingRight = UDim.new(0.1, 0),
				PaddingTop = UDim.new(0.1, 0),
			}),
		}),

		modelViewport({
			Model = itemModelSource,
			ViewOffset = Vector3.new(0, 0, 1.5),
			BackgroundTransparency = 0.6,
			BackgroundColor3 = Styles.Colors.LightGray,
		}),
	})
end
