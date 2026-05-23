--main

local menori = require("menori")

local ml = menori.ml
local vec3 = ml.vec3
local quat = ml.quat
local mat4 = ml.mat4

local a = {}

local menoriLoad = function()
	local depth_shader = love.graphics.newShader("model_depth.glsl")
	depth_frag = menori.utils.shader_preprocess(love.filesystem.read("model_depth.glsl"))

	local WallsDepth = menori.UniformList:extend("WallsDepth")
	function WallsDepth:init(tex)
		WallsDepth.super.init(self)
		self:set("tex", tex)
	end

	-- Создаём кастомный материал

	local _, _, w, h = menori.app:get_viewport()

	local w, h = 640 / 2, 480 / 2
	local aspect = w / h
	local fov_horizontal_rad = 1.0471975511965976
	local fov_vertical_rad = 2 * math.atan(math.tan(fov_horizontal_rad / 2) / aspect)
	local fov_vertical_deg = fov_vertical_rad * 180 / math.pi --fov_vertical_rad * 180 / math.pi

	camera = menori.PerspectiveCamera(fov_vertical_deg, aspect, 0.5, 1024)
	environment = menori.Environment(camera)

	print(environment.uniform_list)

	root_node = menori.Node()

	local gltf = menori.glTFLoader.load("examples/assets/etrian_odyssey_3_monk.glb")

	local scenes = menori.NodeTreeBuilder.create(gltf, function(scene, builder)
		animations = menori.glTFAnimations(builder.animations)
		animations:set_action(1)

		scene:traverse(function(node)
			if node.mesh then
				node.material.name = "a"
				node.material:set_shader_code(nil, depth_frag)
				node:update_shader()
				--node.material:set("baseColor", { 0.85, 0.95, 1.0, 1.0 })
				a.shader = node.material:get_shader()
				--node.material.shader_fragcode = nil --love.filesystem.read("model_depth.glsl")
			end
		end)
	end)

	root_node:attach(scenes[1])
	scenes[1].position = vec3(19, 0.0, 12)

	local scenes = menori.NodeTreeBuilder.create(gltf, function(scene, builder)
		animations = menori.glTFAnimations(builder.animations)
		animations:set_action(1)

		scene:traverse(function(node)
			if node.scale.y < 1.5 then
				node.scale.y = 1.3 --menori.ml.vec3(1.5, 1.5, 1.5)
				--node.scale.x = 1.3
				--node.scale.z = 1.3
				--node:set_scale(1.2, 1.2, 1.2)
			end
			if node.mesh then
				node.material.name = "a"
				node.material:set_shader_code(nil, depth_frag)
				node:update_shader()

				--node.scale = menori.ml.vec3(10.5, 10.5, 10.5)
				--node.material:set("baseColor", { 0.85, 0.95, 1.0, 1.0 })
				a.shader = node.material:get_shader()
				--node.material.shader_fragcode = nil --love.filesystem.read("model_depth.glsl")
			end
		end)
	end)

	root_node:attach(scenes[1])
	scenes[1].position = vec3(20.2, 6.0, 17.3)

	local scenes = menori.NodeTreeBuilder.create(gltf, function(scene, builder)
		animations = menori.glTFAnimations(builder.animations)
		animations:set_action(1)

		scene:traverse(function(node)
			if node.mesh then
				node.material.name = "a"
				node.material:set_shader_code(nil, depth_frag)
				node:update_shader()
				--node.material:set("baseColor", { 0.85, 0.95, 1.0, 1.0 })
				a.shader = node.material:get_shader()
				--node.material.shader_fragcode = nil --love.filesystem.read("model_depth.glsl")
			end
		end)
	end)

	root_node:attach(scenes[1])
	scenes[1].position = vec3(17.2, 0.0, 17.3)
end

menoriLoad()

--local w,h = 640/2, 480/2
--local aspect = w / h
--   local fov_horizontal_rad = 1.0472
--  local fov_vertical_rad = 2 * math.atan(math.tan(fov_horizontal_rad / 2) / aspect)
--   local fov_vertical_deg = fov_vertical_rad * 180 / math.pi
-- ПОДМЕНА МАТРИЦЫ ПРОЕКЦИИ
--local fov_horizontal_rad = 1.0472
--local aspect = 320 / 240
--local fov_vertical_rad = 2 * math.atan(math.tan(fov_horizontal_rad / 2) / aspect)
--local fov_vertical_deg = 90 --fov_vertical_rad * 180 / math.pi
--local near = 0.5
--local far = 1024

-- Используем тот же mat4, что и в Menori
--local proj = mat4():perspective_RH_NO(fov_vertical_deg, aspect, near, far)
--camera.m_projection = proj
--camera.m_inv_projection = proj:clone():inverse()

local scene = menori.Scene()
--------
--love.window.setVSync(true)
--require("FRAMELOOP")

local lg = love.graphics
local lk = love.keyboard
--local lw = love.window

-- Параметры игрока
player = {
	x = 16 * 64,
	y = 18 * 64,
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
fullScreen = true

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
local palette = {
	{ 0.05, 0.02, 0.15 }, -- глубокий индиго / тёмная ночь
	{ 0.35, 0.10, 0.55 }, -- фиолетово-пурпурный (мистик)
	{ 0.95, 0.45, 0.65 }, -- неоново-розовый (ретро-вейв)
	{ 1.00, 0.92, 0.88 }, -- тёплый белый с лёгким персиком
}

local postProcess_shader = love.graphics.newShader("postprocess.glsl")

postProcess_shader:send(
	"u_palette",
	palette[1],
	palette[2],
	palette[3],
	palette[4],
	palette[5],
	palette[6],
	palette[7],
	palette[8],
	palette[9],
	palette[10],
	palette[11],
	palette[12],
	palette[1],
	palette[2],
	palette[3],
	palette[4],
	palette[5],
	palette[6],
	palette[7],
	palette[8],
	palette[9],
	palette[10],
	palette[11],
	palette[12]
)
--shader:send("u_screenSize", { WINDOW_W/8, WINDOW_H/8})

function love.update(dt)
	--[[
	scene:update_nodes(root_node, environment)

	local q = quat.from_euler_angles(0, math.rad(-player.rot), math.rad(0)) * vec3.unit_z * 2.0
	local v = vec3(player.x/64, 0.5, player.y/64)
	camera.center = v
	camera.eye = q + v
	camera:update_view_matrix()

	animations:update(dt)
]]

	local angleRad = math.rad(player.rot)
	local forward = vec3(math.cos(angleRad), 0, math.sin(angleRad))
	local eye = vec3(player.x / 64, 1, player.y / 64) -- позиция глаз игрока (пол, Y=0.5)
	local center = eye + forward -- точка, куда смотрим (вперёд)

	camera.eye = eye
	camera.center = center
	camera:update_view_matrix()
	animations:update(dt)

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

	-- Добавить в начало файла параметр
	local interactRange = 64 * 5 -- в мировых единицах, например 2 клетки (2*64=128)

	-- В love.update заменить блок pressedKey == "e" на:
	--if pressedKey == "e" then
	local rad = math.rad(player.rot)
	local stepX = math.cos(rad) * gridSize -- шаг размером в клетку
	local stepY = math.sin(rad) * gridSize
	local distance = 0
	local cellX = math.floor(player.x / gridSize)
	local cellY = math.floor(player.y / gridSize)
	local hit = false

	shader:send("wallIdx", 0)
	while distance < interactRange and not hit do
		-- перемещаемся на шаг
		local checkX = player.x + stepX * (distance / gridSize + 0.5)
		local checkY = player.y + stepY * (distance / gridSize + 0.5)
		local ix = math.floor(checkX / gridSize)
		local iy = math.floor(checkY / gridSize)
		local idx = iy * mapW + ix + 1

		if loadedLevel[idx] == 99 or loadedLevel[idx] == 25 then
			--print(idx)
			shader:send("wallIdx", idx)
			if pressedKey == "e" then
				loadedLevel[idx] = 0
				updateMapTexture()
				hit = true
				pressedKey = ""
				break
			end
		end
		distance = distance + gridSize

		if distance > interactRange then
			break
		end
	end

	--end

	if pressedKey == "tab" then
		showMap = not showMap
		pressedKey = ""
	end

	if pressedKey == "end" then
		showFloor = not showFloor
		pressedKey = ""
	end

	-- Масштабирование и полноэкранный режим (как в исходном main.lua)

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

love.window.setMode(1280 * 1.5, 720 * 1.5, { depth = 24 })

whiteTex = love.graphics.newImage(love.image.newImageData(1, 1))
mainTex = love.graphics.newCanvas(640 / 2, 480 / 2)
depthTex = love.graphics.newCanvas(640 / 2, 480 / 2, { readable = true })
mainTex:setFilter("nearest", "nearest")
whiteTex:setFilter("nearest", "nearest")
depthTex:setFilter("nearest", "nearest")

menoriCanvas = love.graphics.newCanvas(640 / 2, 480 / 2)
menoriDepth = love.graphics.newCanvas(640 / 2, 480 / 2)
menoriCanvas:setFilter("nearest", "nearest")
menoriDepth:setFilter("nearest", "nearest")

combinedCanvas = love.graphics.newCanvas(640 / 2, 480 / 2)
combinedCanvas:setFilter("nearest", "nearest")
-- Белый цвет по умолчанию, но для уверенности:
--whiteTex:getData():setPixel(0,0, 1,1,1,1)

setup = { mainTex, depthTex }

local combine_shader = love.graphics.newShader("combine.glsl")

function love.draw()
	love.graphics.setDefaultFilter("nearest", "nearest")
	love.graphics.setDepthMode("lequal", true)
	-- 3D-вид через шейдер
	local w, h = love.graphics.getDimensions() -- или размер вашего прямоугольника
	-- shader:send("u_screenSize", {w, h})

	love.graphics.setCanvas(setup)
	--love.graphics.clear(0, 0, 0, 1, 1, 0)
	--love.graphics.clear(0, 0, 0, 0,1,0)
	love.graphics.clear(0, 0, 0, 0)
	love.graphics.setShader(shader)
	--love.graphics.setColor(1, 1, 1, 1)

	love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())

	--lg.scale(160,160)
	--love.graphics.draw(whiteTex, 0, 0, 0, w, h)

	love.graphics.setShader()
	love.graphics.setCanvas()

	--love.graphics.scale(2, 2)

	--love.graphics.setDepthMode("always", false) -- Не пишем в глубину, всегда рисуем
	--love.graphics.setDepthMode("lequal", true)
	love.graphics.draw(mainTex, 0, 0)
	love.graphics.draw(depthTex, 640 / 2, 0)

	--print(a.shader)
	--depth_frag:send("u_depthTex", depthTex)
	-- love.graphics.clear(0.3, 0.25, 0.2)
	love.graphics.setCanvas({ menoriCanvas, menoriDepth, depth = true })

	love.graphics.clear(0, 0, 0, 0)
	--a.shader:send("u_depthTex", depthTex)
	scene:render_nodes(root_node, environment, {
		node_sort_comp = menori.Scene.alpha_mode_comp,
	})

	love.graphics.setCanvas()

	--love.graphics.draw(depthTex, 0, 0)

	--love.graphics.draw(menoriCanvas, 0, 0)
	love.graphics.draw(menoriDepth, 640 / 2, 0)
	love.graphics.draw(menoriCanvas, 640, 0)

	love.graphics.setCanvas({ combinedCanvas })

	--love.graphics.clear(0, 0, 0, 1, 1, 0)
	--love.graphics.clear(0, 0, 0, 0,1,0)
	love.graphics.clear(0, 0, 0, 0)
	love.graphics.setShader(combine_shader)
	combine_shader:send("u_depthWalls", depthTex)
	combine_shader:send("u_depthMenori", menoriDepth)
	combine_shader:send("u_walls", mainTex)
	combine_shader:send("u_menori", menoriCanvas)
	love.graphics.draw(whiteTex, 0, 0, 0, 320, 240)
	--love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())
	love.graphics.setShader()
	love.graphics.setCanvas()

	love.graphics.draw(combinedCanvas, 640 + 320, 0)

	postProcess_shader:send("u_depthWalls", depthTex)
	postProcess_shader:send("u_depthMenori", menoriDepth)
	love.graphics.setShader(postProcess_shader)

	love.graphics.draw(combinedCanvas, 0, 240, 0, 3, 3)
	love.graphics.setShader()

	-- Карта поверх, если включена
	if showMap then
		lg.setColor(1, 1, 1)
		drawMap()
	end

	-- Прицел (как в оригинале)
	lg.setPointSize(1)
	lg.circle("fill", lg.getWidth() / 2, lg.getHeight() / 2, 1)

	lg.print(math.floor(player.x / 64) .. " " .. math.floor(player.y / 64))
end

function love.keypressed(key)
	pressedKey = key
	if key == "escape" then
		love.event.quit()
	end

	if key == "f" then
		love.window.setFullscreen(not love.window.getFullscreen())
	end
end

function love.keyreleased(key)
	if key == pressedKey then
		pressedKey = ""
	end
end
