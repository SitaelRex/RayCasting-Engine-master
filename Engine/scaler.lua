--! Graphics scaler for smaller games. Just load it in the draw file and match the resolution to the conf file.
local scaler = {}

function scaler.scale(sx, sy)

    local sw = love.graphics.getWidth() -- screen width
    local sh = love.graphics.getHeight() -- screen height
    local gw = sx -- game width
    local gh = sy -- game height
    local sX = 0 -- scale factor x
	local sY = 0 -- scale factor y
    local t = {x = 0, y = 0} -- translate amount

    if sw / sh < gw / gh then

        sX = sw / gw
		sY = sh / gh
        gw = gw * sX
        gh = gh * sY
        translate = {x = 0, y = math.abs(sh - gh) / 2}

    else

        sY = sh / gh
		sX = sw / gw
        gw = gw * sX
        gh = gh * sY
        translate = {x = math.abs(sw - gw) / 2, y = 0}

    end

    love.graphics.translate(t.x, t.y)
    love.graphics.scale(sX, sY)
end

function scaleMouse(x, y)

    -- assume there's scale factor s and translate amount t

    x = x - t.x
    y = y - t.y
    x = x / s
    y = y / s

    return x, y

end

return scaler