--[[BUGS:
"BOX" correction closes gap in texture, but leaves a 1 pixel overlap that is very noticeable
Gridsize of 32 only works with 32x32 textures unless textureX is doubled and then it still doesn't look right
Setting Gridsize the 64 makes the map bigger, the player slower, and the game render a little chunkier.
]]--
local game = {}

	--x = radius * math.cos(angle);
	--y = radius * math.sin(angle);
	--[[PLAYER VARS]]--
	playerStareX = windowWidth/2
	playerStareY = windowHeight/2
	playerX = 1900
	playerY = 3700
	playerZ = 0
	playerRot = 0
	turnSpeed = 150
	speed = 30
	directionX = 0
	directionY = 0
	playerGridX = 0
	playerGridY = 0
	playerGridXOffsetAdd = 0
	playerGridYOffsetAdd = 0
	--[[GENERAL VARS]]--
	textureSize = 64
	levelNum = 1
	showFloor = false
	basePixelScale = 1
	pixelScale = basePixelScale*scaleFactor
	textR = 1
	textG = 1
	textB = 1
	showMap = false
	--[[MAP VARS]]--
	gridX = 64
	gridY = 64
	gridSize = 64
	xo = 0
	yo = 0
	--This data can be used to make the game "low-res" for lower process machines, but isn't really needed except for nostalgia purposes
	fov = windowWidth
	rayOffset = windowWidth/2
	radDeg = 0.00349066

	loadedLevel = levelData[levelNum][1]
	levelFloor = levelData[levelNum][2]
	levelCeil = levelData[levelNum][3]

function game:reset()

end

function game:update(dt)

	--Update player facing direction--
	directionX = 10 * math.cos(math.rad(playerRot))
	directionY = 10 * math.sin(math.rad(playerRot))
	--Collision Detector-
	local xo = 0
	local yo = 0
	if math.cos(math.rad(playerRot)) < 0 then
		xo = -25
	else
		xo = 25
	end
	if math.sin(math.rad(playerRot)) < 0 then
		yo = -25
	else
		yo = 25
	end
	playerGridX = math.floor(playerX/gridSize)
	playerGridXOffsetAdd = math.floor((playerX+xo)/gridSize)
	playerGridXOffsetSub = math.floor((playerX-xo)/gridSize)
	playerGridY = math.floor(playerY/gridSize)
	playerGridYOffsetAdd = math.floor((playerY+yo)/gridSize)
	playerGridYOffsetSub = math.floor((playerY-yo)/gridSize)
	--Movement keys for turning and moving--
	if lk.isDown("d") then
		playerRot = math.ceil(playerRot + turnSpeed * dt)
	elseif lk.isDown("a") then
		playerRot = math.floor(playerRot - turnSpeed * dt)
	end
	if lk.isDown("w") then
		if loadedLevel[playerGridY*gridX+playerGridXOffsetAdd] == 0 then
			playerX = (playerX + (directionX*speed) * dt)
		end
		if loadedLevel[playerGridYOffsetAdd*gridX+playerGridX] == 0 then
			playerY = (playerY + (directionY*speed) * dt)
		end
	elseif lk.isDown("s") then
		if loadedLevel[playerGridY*gridX+playerGridXOffsetSub] == 0 then
			playerX = (playerX - (directionX*speed) * dt)
		end
		if loadedLevel[playerGridYOffsetSub*gridX+playerGridX] == 0 then
			playerY = (playerY - (directionY*speed) * dt)
		end
	end
	if pressedKey == "e" then
		if loadedLevel[playerGridYOffsetAdd*gridX+playerGridXOffsetAdd] == 99 or loadedLevel[playerGridYOffsetAdd*gridX+playerGridXOffsetAdd] == 25 then
			loadedLevel[playerGridYOffsetAdd*gridX+playerGridXOffsetAdd] = 0
		end
		pressedKey = ""
	end
	if pressedKey == "tab" then
		if showMap == false then
			showMap = true
			pressedKey = ""
		else
			showMap = false
			pressedKey = ""
		end
	end
	if pressedKey == "end" then
		if showFloor then
			showFloor = false
		elseif not showFloor then
			showFloor = true
		end
		pressedKey = ""
	end
	--Make sure the rotation never goes above or below 360/0--
	if playerRot > 359 then
		playerRot = 0
	elseif playerRot < 0 then
		playerRot = 359
	end	
end

function drawMap() --Draws the overlay map and player icon on screen

	for y=0, gridY-1 do
		for x=1, gridX do
			if loadedLevel[y*gridX+x] > 0 then
				lg.rectangle("fill",x*3,y*3,3,3)
			--else
				--lg.rectangle("line",x*gridSize,y*gridSize,gridSize,gridSize)
			end
		end
	end	
	-- Draw the player
	lg.circle("line",playerX/21,playerY/21,3)
	lg.line(playerX/21,playerY/21,playerX/21 + directionX, playerY/21 + directionY)
end

function rayDist(ax,ay,bx,by,ang)

	return math.sqrt((bx-ax)*(bx-ax) + (by - ay)*(by-ay))

end
--[[ALL THE RAYCAST/RENDER CODE IS IN HERE]]--
function drawRay()
	--Bitshift only works on powers of 2 so no 24 grid, but can go to 128 or 256 for larger textures.
	if gridSize == 64 then
		bitShift = 6
	elseif gridSize == 32 then
		bitShift = 5
	elseif gridSize == 16 then
		bitShift = 4
	end
	rayAngle = math.rad(playerRot)-radDeg*rayOffset
	if rayAngle < 0 then
		rayAngle = rayAngle + 2*math.pi
	end
	if rayAngle > 2*math.pi then
		rayAngle = rayAngle - 2*math.pi
	end
	
	for r=0,fov do
		--Vertical and Horizontal texture holds
		vertTexture = 0
		horiTexture = 0
		--Horizontal Check
		dof = 0
		disH=1000000
		horizontalHitX = playerX
		horizontalHitY = playerY
		aTan = -1/math.tan(rayAngle)
		if rayAngle > math.pi then --Looking up
			rayY = bit.lshift(bit.rshift(playerY,bitShift),bitShift)-0.0001
			rayX = (playerY - rayY)*aTan+playerX
			yo = -gridSize
			xo = -yo*aTan
		end
		if rayAngle < math.pi then --Looking down
			rayY = bit.lshift(bit.rshift(playerY,bitShift),bitShift)+gridSize
			rayX = (playerY - rayY)*aTan+playerX
			yo = gridSize
			xo = -yo*aTan
		end
		if rayAngle == 0 or rayAngle == math.pi then
			rayX = playerX
			rayY = playerY
			dof = 64
		end
		while dof < 64 do
			wallX = bit.rshift(rayX-0.5,bitShift)
			--[[LOVE2D ONLY "SEES" LEFT AND TOP LINES THIS CODE ADDS BOTTOM/RIGHT DISTANCES FOR RAYS]]--
			if rayAngle > math.pi then
				wallY = bit.rshift(rayY+yo,bitShift)
			end
			if rayAngle < math.pi then
				wallY = bit.rshift(rayY,bitShift)
			end
			gridPosition = wallY*gridX+wallX
			if gridPosition > 0 and gridPosition<gridX*gridY and loadedLevel[gridPosition] > 0 then
				horiTexture = loadedLevel[gridPosition]
				horizontalHitX = rayX
				horizontalHitY = rayY
				disH = rayDist(playerX, playerY, horizontalHitX, horizontalHitY, rayAngle)
				dof = 64
			else
				rayX = rayX + xo
				rayY = rayY + yo
				dof = dof+1
			end
		end
		--Vertical Check
		dof = 0
		disV=250000
		verticalHitX = playerX
		verticalHitY = playerY
		nTan = -math.tan(rayAngle)
		if rayAngle > math.pi/2 and rayAngle < (3*math.pi)/2 then
			rayX = bit.lshift(bit.rshift(playerX,bitShift),bitShift)-0.0001
			rayY = (playerX - rayX)*nTan+playerY
			xo = -gridSize
			yo = -xo*nTan
		end
		if rayAngle < math.pi/2 or rayAngle > (3*math.pi)/2 then
			rayX = bit.lshift(bit.rshift(playerX,bitShift),bitShift)+gridSize
			rayY = (playerX - rayX)*nTan+playerY
			xo = gridSize
			yo = -xo*nTan
		end
		if rayAngle == 0 or rayAngle == math.pi then
			rayX = playerX
			rayY = playerY
			dof = 64
		end
		while dof < 64 do
			--[[LOVE2D ONLY "SEES" LEFT AND TOP LINES THIS CODE ADDS BOTTOM/RIGHT DISTANCES FOR RAYS]]--
			if rayAngle > math.pi/2 and rayAngle < (3*math.pi)/2 then
				wallX = bit.rshift(rayX+xo,bitShift)
			end
			if rayAngle < math.pi/2 or rayAngle > (3*math.pi)/2 then
				wallX = bit.rshift(rayX,bitShift)
			end
			wallY = bit.rshift(rayY-0.5,bitShift)
			gridPosition = wallY*gridX+wallX
			if gridPosition > 0 and gridPosition<gridX*gridY and loadedLevel[gridPosition] > 0 then
				vertTexture = loadedLevel[gridPosition]
				verticalHitX = rayX
				verticalHitY = rayY
				disV = rayDist(playerX, playerY, verticalHitX, verticalHitY, rayAngle)
				dof = 64
			else
				rayX = rayX + xo
				rayY = rayY + yo
				dof = dof+1
			end
		end
		wallShade = 1 --Set max shader value for all walls
		--Check ray distances to find "closest" ray to render
		if disV<disH then horiTexture=vertTexture rayX=verticalHitX rayY=verticalHitY rayHitDist = disV wallShade = 0.5 end
		if disH<disV then rayX=horizontalHitX rayY=horizontalHitY rayHitDist = disH end
		rayAngle = rayAngle+radDeg
		if rayAngle < 0 then
			rayAngle = rayAngle + 2*math.pi
		end
		if rayAngle > 2*math.pi then
			rayAngle = rayAngle - 2*math.pi
		end

		--[[CORRECTS RAYANGLE LINE WARPINP/MAKES WALLS STRAIGHT]]--
		lineCorrection = math.rad(playerRot)-rayAngle
		if lineCorrection < 0 then
			lineCorrection = lineCorrection + 2*math.pi
		end
		if lineCorrection > 2*math.pi then
			lineCorrection = lineCorrection - 2*math.pi
		end
		rayHitDist = rayHitDist*math.cos(lineCorrection)
		lineHeight = (gridSize*windowHeight)/rayHitDist
		lineOffset = (windowHeight/2)-(lineHeight/2)
		
		--[[LUA "ROUNDING" FUNCTION FOR INTEGERS]]--
		--I've used this less and less as most of 3DSage's code can be converted using math.floor (not math.ceil). Leaving here in case it's needed
		function makeInt(v,p)
			local scale = math.pow(100,p or 0)
			local result = math.floor(math.abs(v)*scale+0.5) / scale
			if v < 0 then
				result = -result
			end
			return result
		end
		pixelScale = basePixelScale*scaleFactor
		lg.setPointSize(pixelScale) --Larger point size to create solid texture
		textureY = -64 --Makes up for LUA starting tables at 1 and not 0 this is the only place I need this apparently. Probably from checking if grid > 0. Something not done on floor and ceiling...
		--Which is fine since you need a 0 to move around on an open grid, but a 0 on floor or ceiling is missing.
		--If you change the 0 on floor and ceiling (if it doesn't explode the current rendering code) you could probably make "skylights" of 0 alpha values to show a skybox behind or something.
		textureX = 0
		textureYOffset = 0
		textureXOffset = 0
		if wallShade == 1 then
			textureX = math.floor(rayX)%textureSize
			if math.deg(rayAngle) > 0 and math.deg(rayAngle) < 180 then --Flip North/South facing direction and draw textures
				textureX = (textureSize-1)-textureX
			end
		else
			textureX = math.floor(rayY)%textureSize
			if math.deg(rayAngle) > 90 and math.deg(rayAngle) < 270 then --Flip East/West facing direction and draw textures
				textureX = (textureSize-1)-textureX
			end
		end
		textureYStep = textureSize/lineHeight
		wallTable = {} --Table for all the points
		--[[FOR LOOP TO CREATE ALL THE TEXTURED POINTS]]--
		for y=0, lineHeight do
			--This piece of mess "fixes" 3DSage's "Vertical texture map only" precoding. It "should" work with any texture width and wrap and adjust accordingly. Untested outside 64x64 on a 64 grid size map.
			--It does not exceed the boundaries of the test map included here. You can use the first (0) and last (114) texture without error. So it works.
			textureYOffset = math.ceil(horiTexture/(wallWidth/textureWidth))*textureHeight-(math.floor(horiTexture/(wallWidth/textureWidth)))
			textureXOffset = horiTexture
			local pixel = math.floor(textureY+textureYOffset)*wallWidth+math.floor(textureX)+((textureXOffset*textureWidth)-textureWidth)
			--Commented code is for debugging texture holes so that LOVE2D doesn't crash and instead shows where the holes are
			--if pixel > 0 then
				red = wallMap[pixel+1][3]
				green = wallMap[pixel+1][4]
				blue = wallMap[pixel+1][5]
			--[[else
				red = 0.5
				green = 0.2
				blue = 0.7
			end]]--

			table.insert(wallTable,{r*(windowWidth/fov),y+lineOffset,red*wallShade,green*wallShade,blue*wallShade})
			textureY = textureY+textureYStep
		end
		lg.points(wallTable) --Render the points
		--[[DRAWING THE FLOOR AND CEILING]]--
		floorTable = {}
		ceilTable = {}
		if showFloor then
			for y=lineOffset+2+lineHeight, windowHeight do --The "2" here adjusts the floor/ceiling height away from the walls to keep it in line. Make it bigger for more floors like ROTT?
				distY=y-(windowHeight/2)
				textureX = playerX + math.cos(rayAngle)*(windowHeight/2)*textureSize/distY/math.cos(lineCorrection)-0.5 --This better aligns E/W ceil/floor textures, but there's still a gap...
				textureY = playerY + math.sin(rayAngle)*(windowHeight/2)*textureSize/distY/math.cos(lineCorrection)
				floorText = levelFloor[math.floor(textureY/textureSize)*gridX+math.floor(textureX/textureSize)]
				ceilText = levelCeil[math.floor(textureY/textureSize)*gridX+math.floor(textureX/textureSize)]
				
				fltextureYOffset = math.ceil(floorText/(wallWidth/textureWidth))*textureHeight-math.ceil(floorText/(wallWidth/textureWidth))
				fltextureXOffset = floorText
				--This mess of code renders the floor and ceiling and puts the correct textures in the correct places.
				--Maybe put this into some form of separate function, but unsure if that's even worth it? Or if it would work...
				if floorText > 0 then
					flpixel = math.floor(bit.band(textureY,textureWidth-1)-textureHeight+1+fltextureYOffset)*wallWidth+math.floor(bit.band(textureX,textureWidth-1))-textureWidth+(fltextureXOffset*textureWidth)
				else
					flpixel = math.floor(bit.band(textureY,textureWidth-1)+fltextureYOffset)*wallWidth+math.floor(bit.band(textureX,textureWidth-1))+(fltextureXOffset*textureWidth)
				end
				local flRed = wallMap[flpixel+1][3]
				local flGreen = wallMap[flpixel+1][4]
				local flBlue = wallMap[flpixel+1][5]
				
				cltextureYOffset = math.ceil(ceilText/(wallWidth/textureWidth))*textureHeight-math.ceil(ceilText/(wallWidth/textureWidth))
				cltextureXOffset = ceilText
				
				if ceilText > 0 then
					clpixel = math.floor(bit.band(textureY,textureWidth-1)-textureHeight+1+cltextureYOffset)*wallWidth+math.floor(bit.band(textureX,textureWidth-1))-textureWidth+(cltextureXOffset*textureWidth)
				else
					clpixel = math.floor(bit.band(textureY,textureWidth-1)+cltextureYOffset)*wallWidth+math.floor(bit.band(textureX,textureWidth-1))+(cltextureXOffset*textureWidth)
				end
				
				local clRed = wallMap[clpixel+1][3]
				local clGreen = wallMap[clpixel+1][4]
				local clBlue = wallMap[clpixel+1][5]
				table.insert(floorTable,{r*(windowWidth/fov),y,flRed,flGreen,flBlue})
				table.insert(ceilTable,{r*(windowWidth/fov),windowHeight-y,clRed,clGreen,clBlue})
			end
			lg.points(floorTable)
			lg.points(ceilTable)
		end
		lg.setPointSize(1)
		lg.setColor(1,1,1)
	end
end

function game:draw()
	--[[DEBUG]]--

	--Quick floor and ceiling rectangles in case you don't want textures--
	if not showFloor then
		lg.setColor(0.2,0.2,0.2)
		lg.rectangle("fill",0,0,windowWidth,windowHeight/2)
		lg.setColor(0.3,0.3,0.3)
		lg.rectangle("fill",0,windowHeight/2,windowWidth,windowHeight)
		lg.setColor(1,1,1)
	end
	--Draw game stuff
	drawRay()
	if showMap == true then
		drawMap()
	end
	--Draw Hud stuff--
	lg.circle("fill",playerStareX,playerStareY,0.5) --Crosshair
end

return game