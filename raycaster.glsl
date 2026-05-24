// ==================== ВЕРШИННЫЙ ШЕЙДЕР ====================
#ifdef VERTEX
varying vec4 vert;

vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vert = transform_projection * vertex_position;
    return vert;
}
#endif

// ==================== ФРАГМЕНТНЫЙ ШЕЙДЕР ====================
#ifdef PIXEL
varying vec4 vert;
uniform Image MainTex;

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
extern int wallIdx;

const float PI = 3.14159265358979323846;
const float FOV = 1.0471975511965976;
const float VIRTUAL_W = 320.0; // 640/2
const float VIRTUAL_H = 240.0; // 480/2
const float PLAYER_HEIGHT = 64.0;
const float ASPECT = VIRTUAL_W / VIRTUAL_H;
const float VERTICAL_FOV_RAD = 2.0 * atan(tan(FOV / 2.0) / ASPECT);
const float WALL_HEIGHT_SCALE = 0.5;

// Параметры глубины (near/far)
const float NEAR_PLANE = 0.5;
const float FAR_PLANE = 1024.0;

// Вспомогательные функции получения ID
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
float getDistanceToPoint(vec2 worldPoint, vec2 playerPos) {
    return length(worldPoint - playerPos);
}

// Преобразование глубины (линейная -> нелинейная, под OpenGL)
float computeDepth(float distWorld) {
    float z_e = clamp(distWorld, NEAR_PLANE, FAR_PLANE);
    float z_b = (FAR_PLANE * (z_e - NEAR_PLANE)) / (z_e * (FAR_PLANE - NEAR_PLANE));
    return z_b / 2.0;
}

// Рендер пола/потолка. Возвращает цвет и обновляет worldDist (inout)
vec3 sampleFloorCeil(float y, vec2 pos, vec2 rayDir, float lineCorrection, float virtualHeightTex, inout float worldDist) {
    float halfScreen = VIRTUAL_H * 0.5;
    float distY = (y < halfScreen) ? (halfScreen - y) : (y - halfScreen);

    if (distY < 0.001) {
        return vec3(0.0);
    }

    float cosCorr = cos(lineCorrection);
    float texX_world = pos.x + rayDir.x * virtualHeightTex / distY / cosCorr - 0.5;
    float texY_world = pos.y + rayDir.y * virtualHeightTex / distY / cosCorr;
    ivec2 cell = ivec2(floor(vec2(texX_world, texY_world) / u_gridSize));
    float id = (y < halfScreen) ? getCeilID(cell) : getFloorID(cell);

    if (id > 0.0) {
        float tx = fract(texX_world / u_texSize);
        float ty = fract(texY_world / u_texSize);
        worldDist = getDistanceToPoint(vec2(texX_world, texY_world), pos);
        return sampleAtlas(id, tx, ty).rgb;
    } else {
        return vec3(0.2, 0.2, 0.2);
    }
}

// Нормализация угла в диапазон [0, 2*PI)
float normalizeAngle(float a) {
    if (a < 0.0) a += 2.0 * PI;
    if (a >= 2.0 * PI) a -= 2.0 * PI;
    return a;
}

void effect() {
    vec2 fragCoord = love_PixelCoord;
    float vx = fragCoord.x;
    float vy = fragCoord.y;
    float x = vx + 0.5;
    float y = vy + 0.5;

    // Луч
    float t = vx / VIRTUAL_W;
    float playerRotRad = radians(u_playerRot);
    float rayAngleRad = playerRotRad - FOV / 2.0 + t * FOV;
    rayAngleRad = normalizeAngle(rayAngleRad);
    vec2 rayDir = vec2(cos(rayAngleRad), sin(rayAngleRad));
    vec2 pos = u_playerPos;

    // Поправка на рыбный глаз (общая для всего пикселя)
    float lineCorrection = playerRotRad - rayAngleRad;
    lineCorrection = normalizeAngle(lineCorrection);
    // Чтобы получить косинус, нужно использовать исходный угол без нормализации (но нормализация не меняет cos)
    float cosCorr = cos(lineCorrection);

    // Предрасчёт для пола/потолка
    float tan_half_vert = tan(VERTICAL_FOV_RAD / 2.0);
    float virtualHeightTex = (VIRTUAL_H * 0.5 / tan_half_vert) * WALL_HEIGHT_SCALE * u_texSize;

    // DDA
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

    float distRaw = (side == 0) ? (sideDist.x - deltaDist.x) : (sideDist.y - deltaDist.y);
    vec2 hitPoint = pos + rayDir * distRaw;
    float correctDist = distRaw * cosCorr;

    // Переменные для цвета и глубины
    vec3 finalColor;
    float worldDist = 2000.0; // большое значение по умолчанию (как в оригинале)

    // --- Случай: стена не найдена ---
    if (wallID == 0.0) {
        if (!u_showFloor) {
            finalColor = (y < VIRTUAL_H * 0.5) ? vec3(0.2, 0.2, 0.2) : vec3(0.3, 0.3, 0.3);
            love_Canvases[1] = vec4(1.0, 0.0, 0.0, 1.0);
        } else {
            finalColor = sampleFloorCeil(y, pos, rayDir, lineCorrection, virtualHeightTex, worldDist);
            float depth = computeDepth(worldDist / u_gridSize);
            love_Canvases[1] = vec4(depth, 0.0, 0.0, 1.0);
        }
        love_Canvases[0] = vec4(finalColor, 1.0);
        return;
    }

    // --- Стена найдена: вычисляем её столбец ---
    float lineHeight = (VIRTUAL_H * u_gridSize) / (correctDist * tan_half_vert) * WALL_HEIGHT_SCALE;
    float lineOffset = (VIRTUAL_H - lineHeight) * 0.5;

    // --- Пиксель выше/ниже стены → пол/потолок ---
    if (y < lineOffset || y > lineOffset + lineHeight) {
        if (!u_showFloor) {
            finalColor = (y < VIRTUAL_H * 0.5) ? vec3(0.2, 0.2, 0.2) : vec3(0.3, 0.3, 0.3);
            love_Canvases[1] = vec4(1.0, 0.0, 0.0, 1.0);
        } else {
            finalColor = sampleFloorCeil(y, pos, rayDir, lineCorrection, virtualHeightTex, worldDist);
            float depth = computeDepth(worldDist / u_gridSize);
            love_Canvases[1] = vec4(depth, 0.0, 0.0, 1.0);
        }
        love_Canvases[0] = vec4(finalColor, 1.0);
        return;
    }

    // --- Рисуем стену ---
    float textureX;
    if (side == 0) {
        textureX = fract(hitPoint.y / u_texSize);
        if (rayDir.x > 0.0) textureX = 1.0 - textureX;
    } else {
        textureX = fract(hitPoint.x / u_texSize);
        if (rayDir.y < 0.0) textureX = 1.0 - textureX;
    }
    textureX = 1.0 - textureX;

    float textureY = (y - lineOffset) / lineHeight;
    vec3 wallColor = sampleAtlas(wallID, textureX, textureY).rgb;
    finalColor = wallColor;

    // Отладочная подсветка граней стены (не влияет на остальную логику)
    if (wallIdx == mapPos.y * 64 + mapPos.x + 1 && ((textureX < 0.01 || textureX > 0.99) || (textureY < 0.01 || textureY > 0.99))) {
        finalColor = vec3(0.9, 0.2, 0.0);
    }

    // Глубина для стены
    float depth = computeDepth(correctDist / u_gridSize);
    love_Canvases[1] = vec4(depth, 0.0, 0.0, 1.0);
    love_Canvases[0] = vec4(finalColor, 1.0);
}
#endif
