function love.conf(t)
	t.window.width = 840
	t.window.height = 480

	t.window.title = "Game Name"
	t.window.icon = nil --Replace with icon image for game

	--t.window.borderless = false
	--t.window.resizable = false
	t.window.depth = 8
	t.window.vsync = 0
	t.window.fullscreen = false --Change to make fullscreen
	t.window.fullscreentype = "desktop" --Change for mobile builds
end
