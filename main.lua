local lg = love.graphics
local lk = love.keyboard
local lw = love.window

local WINDOW_W = 640
local WINDOW_H = 480
local BASE_W = 320 -- для масштабирования
local BASE_H = 200

-- Параметры игрока
player = {
	x = 1900,
	y = 3700,
	rot = 0,
	turnSpeed = 150,
	speed = 360,
}

gridSize = 64
textureSize = 64
mapW, mapH = 64, 64

-- Глобальные переменные (как в исходнике)
pressedKey = ""
showMap = false
showFloor = true

-- Масштабирование и фулскрин
scaleFactor = 4
fullScreen = false

require("Game/levels")
if not levelData then
	error("levelData not loaded")
end

local loadedLevel = levelData[1][1]
local levelFloor = levelData[1][2]
local levelCeil = levelData[1][3]

-- Загрузка атласа стен
local atlasImg = love.image.newImageData("Assets/Imgs/walls.png")
local atlasTexture = lg.newImage(atlasImg)
atlasTexture:setFilter("nearest", "nearest")
local atlasW, atlasH = atlasImg:getDimensions()

-- Текстуры пола и потолка
local floorImgData = love.image.newImageData(mapW, mapH)
local ceilImgData = love.image.newImageData(mapW, mapH)
for y = 0, mapH - 1 do
	for x = 0, mapW - 1 do
		local f = levelFloor[y * mapW + x + 1] or 0
		local c = levelCeil[y * mapW + x + 1] or 0
		floorImgData:setPixel(x, y, f / 255, 0, 0, 1)
		ceilImgData:setPixel(x, y, c / 255, 0, 0, 1)
	end
end
local floorTexture = lg.newImage(floorImgData)
local ceilTexture = lg.newImage(ceilImgData)
floorTexture:setFilter("nearest", "nearest")
ceilTexture:setFilter("nearest", "nearest")

-- Шейдер
local shader = lg.newShader(love.filesystem.read("raycaster.glsl"))

-- Функция обновления текстуры карты (при изменении loadedLevel)
local function updateMapTexture()
	local imgData = love.image.newImageData(mapW, mapH)
	for y = 0, mapH - 1 do
		for x = 0, mapW - 1 do
			local v = loadedLevel[y * mapW + x + 1] or 0
			imgData:setPixel(x, y, v / 255, 0, 0, 1)
		end
	end
	local tex = lg.newImage(imgData)
	tex:setFilter("nearest", "nearest")
	shader:send("u_map", tex)
	return tex
end

local mapTexture = updateMapTexture()
shader:send("u_map", mapTexture)
shader:send("u_atlas", atlasTexture)
shader:send("u_floorMap", floorTexture)
shader:send("u_ceilMap", ceilTexture)
shader:send("u_mapSize", { mapW, mapH })
shader:send("u_gridSize", gridSize)
shader:send("u_texSize", textureSize)
shader:send("u_atlasSize", { atlasW, atlasH })
--shader:send("u_screenSize", { WINDOW_W/8, WINDOW_H/8})

-- Функция масштабирования окна (как в исходном main.lua)
local function scaleWindow(factor)
	lw.setMode(BASE_W * factor, BASE_H * factor, { fullscreen = fullScreen })
	-- Обновляем uniform размеров экрана, так как окно изменилось
	--shader:send("u_screenSize", { lg.getWidth(), lg.getHeight() })
end

function love.update(dt)
	-- Движение (WASD)
	if lk.isDown("d") then
		player.rot = player.rot + player.turnSpeed * dt
	end
	if lk.isDown("a") then
		player.rot = player.rot - player.turnSpeed * dt
	end
	if player.rot > 359 then
		player.rot = 0
	elseif player.rot < 0 then
		player.rot = 359
	end

	local rad = math.rad(player.rot)
	local dx = math.cos(rad) * player.speed * dt
	local dy = math.sin(rad) * player.speed * dt

	if lk.isDown("w") then
		local newX = player.x + dx
		local newY = player.y + dy
		local cellX = math.floor(newX / gridSize)
		local cellY = math.floor(player.y / gridSize)
		if loadedLevel[cellY * mapW + cellX + 1] == 0 then
			player.x = newX
		end
		cellX = math.floor(player.x / gridSize)
		cellY = math.floor(newY / gridSize)
		if loadedLevel[cellY * mapW + cellX + 1] == 0 then
			player.y = newY
		end
	end
	if lk.isDown("s") then
		local newX = player.x - dx
		local newY = player.y - dy
		local cellX = math.floor(newX / gridSize)
		local cellY = math.floor(player.y / gridSize)
		if loadedLevel[cellY * mapW + cellX + 1] == 0 then
			player.x = newX
		end
		cellX = math.floor(player.x / gridSize)
		cellY = math.floor(newY / gridSize)
		if loadedLevel[cellY * mapW + cellX + 1] == 0 then
			player.y = newY
		end
	end

	-- Обработка одноразовых клавиш (как в исходном game.lua)
	if pressedKey == "e" then
		local xo = (math.cos(rad) < 0) and -25 or 25
		local yo = (math.sin(rad) < 0) and -25 or 25
		local cellX = math.floor((player.x + xo) / gridSize)
		local cellY = math.floor((player.y + yo) / gridSize)
		local idx = cellY * mapW + cellX + 1
		if loadedLevel[idx] == 99 or loadedLevel[idx] == 25 then
			loadedLevel[idx] = 0
			updateMapTexture() -- обновляем карту
		end
		pressedKey = ""
	end

	if pressedKey == "tab" then
		showMap = not showMap
		pressedKey = ""
	end

	if pressedKey == "end" then
		showFloor = not showFloor
		pressedKey = ""
	end

	-- Масштабирование и полноэкранный режим (как в исходном main.lua)
	if pressedKey == "pageup" then
		if scaleFactor < 6 and not lw.getFullscreen() then
			scaleFactor = scaleFactor + 1
			scaleWindow(scaleFactor)
		end
		pressedKey = ""
	end
	if pressedKey == "pagedown" then
		if scaleFactor > 1 and not lw.getFullscreen() then
			scaleFactor = scaleFactor - 1
			scaleWindow(scaleFactor)
		end
		pressedKey = ""
	end
	if lk.isDown("ralt", "lalt") and pressedKey == "return" then
		fullScreen = not fullScreen
		if fullScreen then
			scaleWindow(5) -- условный множитель для фулскрина
		else
			scaleWindow(4) -- возврат к 4
		end
		pressedKey = ""
	end

	-- Отправка uniform в шейдер
	shader:send("u_playerPos", { player.x, player.y })
	shader:send("u_playerRot", player.rot)
	shader:send("u_showFloor", showFloor)
end

-- Отрисовка 2D карты поверх 3D (как в исходном game.lua)
local function drawMap()
	local mw, mh = lg.getWidth(), lg.getHeight()
	local scaleX = mw / (mapW * 3) -- подгоняем под размер окна
	local scaleY = mh / (mapH * 3)
	local offX = 10
	local offY = 10
	for y = 0, mapH - 1 do
		for x = 0, mapW - 1 do
			if loadedLevel[y * mapW + x + 1] > 0 then
				lg.rectangle("fill", offX + x * 3 * scaleX, offY + y * 3 * scaleY, 3 * scaleX, 3 * scaleY)
			end
		end
	end
	-- Игрок на карте
	local px = offX + (player.x / gridSize) * 3 * scaleX
	local py = offY + (player.y / gridSize) * 3 * scaleY
	lg.circle("line", px, py, 3 * scaleX)
	local rad = math.rad(player.rot)
	local dx = math.cos(rad) * 10 * scaleX
	local dy = math.sin(rad) * 10 * scaleY
	lg.line(px, py, px + dx, py + dy)
end


whiteTex = love.graphics.newImage(love.image.newImageData(1, 1))
whiteTex:setFilter("nearest", "nearest")
-- Белый цвет по умолчанию, но для уверенности:
--whiteTex:getData():setPixel(0,0, 1,1,1,1)

function love.draw()
	-- 3D-вид через шейдер
	  local w, h = love.graphics.getDimensions()  -- или размер вашего прямоугольника
   -- shader:send("u_screenSize", {w, h})
    love.graphics.setShader(shader)
    --love.graphics.rectangle("fill", 0, 0, w, h)
	--lg.scale(160,160)
	love.graphics.draw(whiteTex, 0, 0, 0, w, h)

    love.graphics.setShader()

	-- Карта поверх, если включена
	if showMap then
		lg.setColor(1, 1, 1)
		drawMap()
	end

	-- Прицел (как в оригинале)
	lg.setPointSize(1)
	lg.circle("fill", lg.getWidth() / 2, lg.getHeight() / 2, 1)

	lg.print(love.timer.getFPS())
end

function love.keypressed(key)
	pressedKey = key
	if key == "escape" then
		love.event.quit()
	end
end

function love.keyreleased(key)
	if key == pressedKey then
		pressedKey = ""
	end
end
