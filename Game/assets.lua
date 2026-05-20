local assets = {}

textureHeight = 64
textureWidth = 64
wallData = li.newImageData("Assets/Imgs/walls.png")
wallWidth, wallHeight = wallData:getDimensions()
wallMap = {}
wallTexturesX = wallWidth/textureWidth
wallTexturesY = wallHeight/textureHeight

--!TEXTURE READER/LOADER!--
function assets:loadTextures() --Make this a single use dynamic function for more textures... or something.
	for y = 1, wallHeight do
		--wallMap[y] = {}
		for x = 1, wallWidth do
			local r,g,b,a = wallData:getPixel(x-1,y-1)
			table.insert(wallMap,{x,y,r,g,b,a})
		end
	end
end

return assets