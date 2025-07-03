local colors = {
	Stock = Color3.fromHex("#B2B2B2"),
	Strange = Color3.fromHex("#CF6A32"),
}

local function getQualityColor(quality: string?): Color3
	return colors[quality or "Stock"]
end

return {
	Colors = colors,
	GetQualityColor = getQualityColor,
}
