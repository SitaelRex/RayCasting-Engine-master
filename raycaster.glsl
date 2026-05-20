extern Image u_map;
extern Image u_atlas;
extern Image u_floorMap;
extern Image u_ceilMap;
extern vec2 u_mapSize;
extern float u_gridSize;
extern float u_texSize;
extern vec2 u_atlasSize;
extern vec2 u_playerPos;
extern float u_playerRot;
extern bool u_showFloor;

const float PI = 3.14159265358979323846;
const float FOV = 1.0472; // 60°
const float VIRTUAL_W = 640.0 / 5.; // виртуальная ширина (кол-во лучей)
const float VIRTUAL_H = 480.0 / 5.; // виртуальная высота

float getWallID(ivec2 cell) {
    if (cell.x < 0 || cell.y < 0 || cell.x >= int(u_mapSize.x) || cell.y >= int(u_mapSize.y)) return 0.0;
    return Texel(u_map, vec2(cell) / u_mapSize).r * 255.0;
}
float getFloorID(ivec2 cell) {
    if (cell.x < 0 || cell.y < 0 || cell.x >= int(u_mapSize.x) || cell.y >= int(u_mapSize.y)) return 0.0;
    return Texel(u_floorMap, vec2(cell) / u_mapSize).r * 255.0;
}
float getCeilID(ivec2 cell) {
    if (cell.x < 0 || cell.y < 0 || cell.x >= int(u_mapSize.x) || cell.y >= int(u_mapSize.y)) return 0.0;
    return Texel(u_ceilMap, vec2(cell) / u_mapSize).r * 255.0;
}
vec4 sampleAtlas(float id, float texX, float texY) {
    float perRow = floor(u_atlasSize.x / u_texSize);
    float row = floor((id - 1.0) / perRow);
    float col = mod(id - 1.0, perRow);
    vec2 offset = vec2(col * u_texSize, row * u_texSize);
    vec2 coord = (offset + vec2(texX, texY) * u_texSize) / u_atlasSize;
    return Texel(u_atlas, coord);
}

vec4 position(mat4 transform_projection, vec4 vertex_position) {
    return transform_projection * vertex_position;
}

vec4 effect(vec4 color, Image tex, vec2 texCoord, vec2 screenCoord) {
    // Определяем, в каком виртуальном пикселе мы находимся
    float vx = floor(texCoord.x * VIRTUAL_W);
    float vy = floor(texCoord.y * VIRTUAL_H);
    // Центр виртуального пикселя (для текстурных координат пола/потолка)
    float x = vx + 0.5;
    float y = vy + 0.5;

    // Угол луча: от -FOV/2 до +FOV/2, номер луча = vx
    float t = vx / VIRTUAL_W; // от 0 до 1
    float rayAngleRad = radians(u_playerRot) - FOV / 2.0 + t * FOV;
    if (rayAngleRad < 0.0) rayAngleRad += 2.0 * PI;
    if (rayAngleRad >= 2.0 * PI) rayAngleRad -= 2.0 * PI;
    vec2 rayDir = vec2(cos(rayAngleRad), sin(rayAngleRad));
    vec2 pos = u_playerPos;

    // DDA (стандартный алгоритм)
    ivec2 mapPos = ivec2(floor(pos / u_gridSize));
    ivec2 step;
    vec2 sideDist;
    vec2 deltaDist = vec2(abs(1.0 / rayDir.x), abs(1.0 / rayDir.y)) * u_gridSize;

    if (rayDir.x < 0.0) {
        step.x = -1;
        sideDist.x = (pos.x - float(mapPos.x) * u_gridSize) * deltaDist.x / u_gridSize;
    } else {
        step.x = 1;
        sideDist.x = (float(mapPos.x + 1) * u_gridSize - pos.x) * deltaDist.x / u_gridSize;
    }
    if (rayDir.y < 0.0) {
        step.y = -1;
        sideDist.y = (pos.y - float(mapPos.y) * u_gridSize) * deltaDist.y / u_gridSize;
    } else {
        step.y = 1;
        sideDist.y = (float(mapPos.y + 1) * u_gridSize - pos.y) * deltaDist.y / u_gridSize;
    }

    int side = 0;
    float wallID = 0.0;
    const int maxSteps = 64;
    for (int i = 0; i < maxSteps; i++) {
        if (sideDist.x < sideDist.y) {
            sideDist.x += deltaDist.x;
            mapPos.x += step.x;
            side = 0;
        } else {
            sideDist.y += deltaDist.y;
            mapPos.y += step.y;
            side = 1;
        }
        wallID = getWallID(mapPos);
        if (wallID > 0.0) break;
    }

    // Если стены нет — небо/пол
    if (wallID == 0.0) {
        if (!u_showFloor)
            return (y < VIRTUAL_H * 0.5) ? vec4(0.2, 0.2, 0.2, 1.0) : vec4(0.3, 0.3, 0.3, 1.0);
        else {
            float distY = (y < VIRTUAL_H * 0.5) ? (VIRTUAL_H * 0.5 - y) : (y - VIRTUAL_H * 0.5);
            if (distY < 0.001) return vec4(0, 0, 0, 1);
            float lineCorrection = radians(u_playerRot) - rayAngleRad;
            if (lineCorrection < -PI) lineCorrection += 2.0 * PI;
            if (lineCorrection > PI) lineCorrection -= 2.0 * PI;
            float texX = pos.x + rayDir.x * (VIRTUAL_H * 0.5) * u_texSize / distY / cos(lineCorrection) - 0.5;
            float texY = pos.y + rayDir.y * (VIRTUAL_H * 0.5) * u_texSize / distY / cos(lineCorrection);
            ivec2 cell = ivec2(floor(vec2(texX, texY) / u_gridSize));
            float id = (y < VIRTUAL_H * 0.5) ? getCeilID(cell) : getFloorID(cell);
            if (id > 0.0) {
                float tx = fract(texX / u_texSize);
                float ty = fract(texY / u_texSize);
                return sampleAtlas(id, tx, ty);
            } else {
                return vec4(0.2, 0.2, 0.2, 1.0);
            }
        }
    }

    // Расстояние до стены
    float distRaw;
    if (side == 0) distRaw = (sideDist.x - deltaDist.x);
    else distRaw = (sideDist.y - deltaDist.y);
    vec2 hitPoint = pos + rayDir * distRaw;

    float lineCorrection = radians(u_playerRot) - rayAngleRad;
    if (lineCorrection < -PI) lineCorrection += 2.0 * PI;
    if (lineCorrection > PI) lineCorrection -= 2.0 * PI;
    float correctDist = distRaw * cos(lineCorrection);

    float lineHeight = (u_gridSize * VIRTUAL_H) / correctDist;
    float lineOffset = (VIRTUAL_H - lineHeight) * 0.5;

    if (y < lineOffset || y > lineOffset + lineHeight) {
        if (!u_showFloor)
            return (y < VIRTUAL_H * 0.5) ? vec4(0.2, 0.2, 0.2, 1.0) : vec4(0.3, 0.3, 0.3, 1.0);
        else {
            float distY = (y < VIRTUAL_H * 0.5) ? (VIRTUAL_H * 0.5 - y) : (y - VIRTUAL_H * 0.5);
            if (distY < 0.001) return vec4(0, 0, 0, 1);
            float texX = pos.x + rayDir.x * (VIRTUAL_H * 0.5) * u_texSize / distY / cos(lineCorrection) - 0.5;
            float texY = pos.y + rayDir.y * (VIRTUAL_H * 0.5) * u_texSize / distY / cos(lineCorrection);
            ivec2 cell = ivec2(floor(vec2(texX, texY) / u_gridSize));
            float id = (y < VIRTUAL_H * 0.5) ? getCeilID(cell) : getFloorID(cell);
            if (id > 0.0) {
                float tx = fract(texX / u_texSize);
                float ty = fract(texY / u_texSize);
                return sampleAtlas(id, tx, ty);
            } else {
                return vec4(0.2, 0.2, 0.2, 1.0);
            }
        }
    }

    // Текстура стены
    float textureX;
    float wallShade = 1.0;
    if (side == 0) {
        textureX = fract(hitPoint.y / u_texSize);
        if (rayDir.x > 0.0) textureX = 1.0 - textureX;
        wallShade = 0.5;
    } else {
        textureX = fract(hitPoint.x / u_texSize);
        if (rayDir.y < 0.0) textureX = 1.0 - textureX;
        wallShade = 1.0;
    }
    float textureY = (y - lineOffset) / lineHeight;

    vec4 col = sampleAtlas(wallID, textureX, textureY);
    col.rgb *= wallShade;
    return col;
}
