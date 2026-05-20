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
-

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