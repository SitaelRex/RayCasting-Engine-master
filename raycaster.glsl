//raycaster
#ifdef VERTEX
varying vec4 vert;

vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 vert = transform_projection * vertex_position;
    return vert;
}
#endif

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
extern vec3 u_palette[4]; // массив из 4 цветов
extern int wallIdx;

vec3 quantize4(vec3 color) {
    float bestDist = 1e6;
    vec3 bestColor = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        float d = length(color - u_palette[i]);
        if (d < bestDist) {
            bestDist = d;
            bestColor = u_palette[i];
        }
    }
    return bestColor;
}

const float PI = 3.14159265358979323846;
const float FOV = 1.0471975511965976; //1.8546; //1.0472 * 1.0;

const float VIRTUAL_W = 640.0 / 2.;
const float VIRTUAL_H = 480.0 / 2.;
const float PLAYER_HEIGHT = 64.0;

const float ASPECT = VIRTUAL_W / VIRTUAL_H; // 1.333333
const float VERTICAL_FOV_RAD = 2.0 * atan(tan(FOV / 2.0) / ASPECT);
const float WALL_HEIGHT_SCALE = 0.5; // < 0.5 канализвция

const float bayer[16] = float[](
        0.0 / 16.0, 8.0 / 16.0, 2.0 / 16.0, 10.0 / 16.0,
        12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0, 6.0 / 16.0,
        3.0 / 16.0, 11.0 / 16.0, 1.0 / 16.0, 9.0 / 16.0,
        15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0, 5.0 / 16.0
    );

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

// Дизеринг с матрицей Байера и уменьшением глубины цвета
vec3 dither(vec3 color, float dist, vec2 pixCoord) {
    float maxDist = 800.0;
    float strength = clamp(dist / maxDist, 0.0, 1.0);
    int levels = int(mix(128.0, 16.0, strength));
    if (levels >= 256) return color;

    int x = int(mod(pixCoord.x, 4.0));
    int y = int(mod(pixCoord.y, 4.0));
    float bayerValue = bayer[y * 4 + x];
    float threshold = bayerValue / float(levels);

    vec3 quantized = floor(color * float(levels) + threshold) / float(levels);

    // Затемнение: чем выше bayerValue и сила дизеринга, тем темнее
    float darken = 1. - strength * bayerValue * 1.6;
    quantized *= darken;

    return quantized;
}

void effect() {
    vec2 fragCoord = love_PixelCoord;
    //vec4 mmeffect(vec4 color, Image tex, vec2 texCoord, vec2 screenCoord) {
    float vx = fragCoord.x; //floor(texCoord.x * VIRTUAL_W);
    float vy = fragCoord.y; //floor(texCoord.y * VIRTUAL_H);
    float x = vx + 0.5;
    float y = vy + 0.5;

    float t = vx / VIRTUAL_W;
    float rayAngleRad = radians(u_playerRot) - FOV / 2.0 + t * FOV;
    if (rayAngleRad < 0.0) rayAngleRad += 2.0 * PI;
    if (rayAngleRad >= 2.0 * PI) rayAngleRad -= 2.0 * PI;
    vec2 rayDir = vec2(cos(rayAngleRad), sin(rayAngleRad));
    vec2 pos = u_playerPos;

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

    float tan_half_vert = tan(VERTICAL_FOV_RAD / 2.0);

    float distRaw;
    if (side == 0) distRaw = (sideDist.x - deltaDist.x);
    else distRaw = (sideDist.y - deltaDist.y);
    vec2 hitPoint = pos + rayDir * distRaw;

    float lineCorrection = radians(u_playerRot) - rayAngleRad;
    if (lineCorrection < -PI) lineCorrection += 2.0 * PI;
    if (lineCorrection > PI) lineCorrection -= 2.0 * PI;
    float correctDist = distRaw * cos(lineCorrection);

    // ---- Функции для пола/потолка ----
    if (wallID == 0.0) {
        vec3 finalColor;
        float worldDist = 2000.0;
        if (!u_showFloor) {
            finalColor = (y < VIRTUAL_H * 0.5) ? vec3(0.2, 0.2, 0.2) : vec3(0.3, 0.3, 0.3);
        } else {
            float distY = (y < VIRTUAL_H * 0.5) ? (VIRTUAL_H * 0.5 - y) : (y - VIRTUAL_H * 0.5);
            if (distY < 0.001) finalColor = vec3(0, 0, 0);
            else {
                float lineCorrection = radians(u_playerRot) - rayAngleRad;
                if (lineCorrection < -PI) lineCorrection += 2.0 * PI;
                if (lineCorrection > PI) lineCorrection -= 2.0 * PI;
                // Поправка: вместо VIRTUAL_H * 0.5 используем (VIRTUAL_H * 0.5) / tan_half_vert
                float virtualHeight = VIRTUAL_H * 0.5 / tan_half_vert * WALL_HEIGHT_SCALE;
                float texX_world = pos.x + rayDir.x * virtualHeight * u_texSize / distY / cos(lineCorrection) - 0.5;
                float texY_world = pos.y + rayDir.y * virtualHeight * u_texSize / distY / cos(lineCorrection);
                ivec2 cell = ivec2(floor(vec2(texX_world, texY_world) / u_gridSize));
                float id = (y < VIRTUAL_H * 0.5) ? getCeilID(cell) : getFloorID(cell);
                if (id > 0.0) {
                    float tx = fract(texX_world / u_texSize);
                    float ty = fract(texY_world / u_texSize);
                    finalColor = sampleAtlas(id, tx, ty).rgb;
                    worldDist = getDistanceToPoint(vec2(texX_world, texY_world), pos);
                } else {
                    finalColor = vec3(0.2, 0.2, 0.2);
                }
            }
        }
        // vec3 finalColor = finalColor; //dither(wallColor, correctDist, vec2(vx, vy));
        // finalColor = quantize4(finalColor);
        // love_Canvases[1] = vec4((1. - correctDist / 1000.));
        float maxDistWorld = 1000.0; // far плоскости Menori
        float distWorld = correctDist / u_gridSize; // переводим пиксели в мировые единицы
        float depthNormalized = clamp(distWorld / maxDistWorld, 0.0, 1.0);
        // Если хочешь 1.0 для близких объектов, инвертируй: 1.0 - depthNormalized
        // Но для сравнения в combine шейдере нужно, чтобы направление совпадало с моделью
        if (u_showFloor) {
            float maxDistWorld = 1000.0; // far плоскости Menori
            float distWorld = worldDist / u_gridSize; // переводим пиксели в мировые единицы
            float depthNormalized = clamp(distWorld / maxDistWorld, 0.0, 1.0);
            // Если хочешь 1.0 для близких объектов, инвертируй: 1.0 - depthNormalized
            // Но для сравнения в combine шейдере нужно, чтобы направление совпадало с моделью
            float near = 0.5; // <-- ВАШЕ ЗНАЧЕНИЕ NEAR
            float far = 1024.0; // <-- ВАШЕ ЗНАЧЕНИЕ FAR

            // 1. Сначала ограничим distWorld диапазоном [near, far], чтобы избежать выхода за пределы.
            float z_e = clamp(distWorld, near, far);

            // 2. Основная формула нелинейного преобразования.
            float z_b = (far * (z_e - near)) / (z_e * (far - near));

            // 3. Записываем полученное значение в каналы текстуры.
            love_Canvases[1] = vec4(z_b / 2., 0.0, 0.0, 1.0);
            // love_Canvases[1] = vec4(depthNormalized, 0.0, 0.0, 1.0) * 10.;
            //love_Canvases[1] = vec4((1. - worldDist / 1000.));
        } else {
            love_Canvases[1] = vec4(1.0, 0.0, 0.0, 1.0);
        }
        //love_Canvases[1] = vec4(depthNormalized, 0.0, 0.0, 1.0) * 10.;
        //love_Canvases[1] = vec4((1. - worldDist / 1000.));
        //ТУТ НЕ НАДО НИХУЯ В ГЛУБИНУ ПИСАТЬ
        love_Canvases[0] = vec4(finalColor, 1.0);
        return;
    }

    //float lineHeight = (u_gridSize * VIRTUAL_H) / correctDist;
    //float lineOffset = (VIRTUAL_H - lineHeight) * 0.5;

    // --- НАСТРОЙКА: Подбери это значение экспериментально, меняя число.
    // Это число — котангенс половинного вертикального угла обзора.
    // Начни с 1.0 и увеличивай, если стена слишком низкая, или уменьшай, если слишком высокая.
    const float OPENGL_PROJECTION_FACTOR = 1.1; // <-- ЭКСПЕРИМЕНТАЛЬНЫЙ КОЭФФИЦИЕНТ

    // --- РАСЧЁТ ВЫСОТЫ СТЕНЫ ПО СТАНДАРТУ OPENGL ---
    // WALL_HEIGHT_IN_WORLD_UNITS — это высота стены в вашем мире. У вас она равна u_gridSize (64).
    // Если стена в вашем мире имеет высоту 64 условные единицы, то формула будет такой:
    // ... ваш старый код до этого места
    //float tan_half_vert = tan(VERTICAL_FOV_RAD / 2.0);
    float lineHeight = (VIRTUAL_H * u_gridSize) / (correctDist * tan_half_vert) * WALL_HEIGHT_SCALE; //(VIRTUAL_H * u_gridSize) / (correctDist * tan_half_vert);
    float lineOffset = (VIRTUAL_H - lineHeight) * 0.5; //0.5

    if (y < lineOffset || y > lineOffset + lineHeight) {
        vec3 finalColor;
        float worldDist = 2000.0;
        if (!u_showFloor) {
            finalColor = (y < VIRTUAL_H * 0.5) ? vec3(0.2, 0.2, 0.2) : vec3(0.3, 0.3, 0.3);
        } else {
            float distY = (y < VIRTUAL_H * 0.5) ? (VIRTUAL_H * 0.5 - y) : (y - VIRTUAL_H * 0.5);
            if (distY < 0.001) finalColor = vec3(0, 0, 0);
            else {
                float lineCorrection = radians(u_playerRot) - rayAngleRad;
                if (lineCorrection < -PI) lineCorrection += 2.0 * PI;
                if (lineCorrection > PI) lineCorrection -= 2.0 * PI;
                // Поправка: вместо VIRTUAL_H * 0.5 используем (VIRTUAL_H * 0.5) / tan_half_vert
                float virtualHeight = VIRTUAL_H * 0.5 / tan_half_vert * WALL_HEIGHT_SCALE;
                float texX_world = pos.x + rayDir.x * virtualHeight * u_texSize / distY / cos(lineCorrection) - 0.5;
                float texY_world = pos.y + rayDir.y * virtualHeight * u_texSize / distY / cos(lineCorrection);
                ivec2 cell = ivec2(floor(vec2(texX_world, texY_world) / u_gridSize));
                float id = (y < VIRTUAL_H * 0.5) ? getCeilID(cell) : getFloorID(cell);
                if (id > 0.0) {
                    float tx = fract(texX_world / u_texSize);
                    float ty = fract(texY_world / u_texSize);
                    finalColor = sampleAtlas(id, tx, ty).rgb;
                    worldDist = getDistanceToPoint(vec2(texX_world, texY_world), pos);
                } else {
                    finalColor = vec3(0.2, 0.2, 0.2);
                }
            }
        }
        //vec3 finalColor = finalColor; //dither(wallColor, correctDist, vec2(vx, vy));
        // finalColor = quantize4(finalColor);

        if (u_showFloor) {
            float maxDistWorld = 1000.0; // far плоскости Menori
            float distWorld = worldDist / u_gridSize; // переводим пиксели в мировые единицы
            float depthNormalized = clamp(distWorld / maxDistWorld, 0.0, 1.0);
            // Если хочешь 1.0 для близких объектов, инвертируй: 1.0 - depthNormalized
            // Но для сравнения в combine шейдере нужно, чтобы направление совпадало с моделью
            float near = 0.5; // <-- ВАШЕ ЗНАЧЕНИЕ NEAR
            float far = 1024.0; // <-- ВАШЕ ЗНАЧЕНИЕ FAR

            // 1. Сначала ограничим distWorld диапазоном [near, far], чтобы избежать выхода за пределы.
            float z_e = clamp(distWorld, near, far);

            // 2. Основная формула нелинейного преобразования.
            float z_b = (far * (z_e - near)) / (z_e * (far - near));

            // 3. Записываем полученное значение в каналы текстуры.
            love_Canvases[1] = vec4(z_b / 2., 0.0, 0.0, 1.0);
            // love_Canvases[1] = vec4(depthNormalized, 0.0, 0.0, 1.0) * 10.;
            //love_Canvases[1] = vec4((1. - worldDist / 1000.));
        } else {
            love_Canvases[1] = vec4(1.0, 0.0, 0.0, 1.0);
        }

        love_Canvases[0] = vec4(finalColor, 1.0);
        return;
    }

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

    textureX = 1. - textureX;

    wallShade = 1.;
    float textureY = (y - lineOffset) / lineHeight; //* (1.0 / WALL_HEIGHT_SCALE); // (y - lineOffset) / lineHeight;
    vec3 wallColor = sampleAtlas(wallID, textureX, textureY).rgb * wallShade;
    vec3 finalColor = wallColor; //dither(wallColor, correctDist, vec2(vx, vy));
    // finalColor = quantize4(finalColor);

    //float lineCorrection2 = radians(u_playerRot) - rayAngleRad;
    //float distY = (y < VIRTUAL_H * 0.5) ? (VIRTUAL_H * 0.5 - y) : (y - VIRTUAL_H * 0.5);
    //float texX_world = pos.x + rayDir.x * (VIRTUAL_H * 0.5) * u_texSize / distY / cos(lineCorrection2) - 0.5;
    //float texY_world = pos.y + rayDir.y * (VIRTUAL_H * 0.5) * u_texSize / distY / cos(lineCorrection2);
    //ivec2 cell = ivec2(floor(vec2(texX_world, texY_world) / u_gridSize));

    // vec2(cell) / u_mapSize
    if (wallIdx == mapPos.y * 64. + mapPos.x + 1 && ((textureX < 0.01 || textureX > 0.99) || (textureY < 0.01 || textureY > 0.99))) {
        finalColor.g = 0.9;
        finalColor.r = 0.2;
        finalColor.b = 0.0;
    }

    //finalColor.b += getWallID(mapPos) / (64. * 2.);

    //return vec4(finalColor, 1.0);

    // Преобразуем линейную глубину в нелинейную (как требуется OpenGL)
    float maxDistWorld = 1000.0; // far плоскости Menori
    float distWorld = correctDist / u_gridSize; // переводим пиксели в мировые единицы
    float depthNormalized = clamp(distWorld / maxDistWorld, 0.0, 1.0);
    // Если хочешь 1.0 для близких объектов, инвертируй: 1.0 - depthNormalized
    // Но для сравнения в combine шейдере нужно, чтобы направление совпадало с моделью
    // Параметры камеры Menori: near = 0.065, far = 64.0
    float near = 0.5; // <-- ВАШЕ ЗНАЧЕНИЕ NEAR
    float far = 1024.0; // <-- ВАШЕ ЗНАЧЕНИЕ FAR

    // 1. Сначала ограничим distWorld диапазоном [near, far], чтобы избежать выхода за пределы.
    float z_e = clamp(distWorld, near, far);

    // 2. Основная формула нелинейного преобразования.
    float z_b = (far * (z_e - near)) / (z_e * (far - near));

    // 3. Записываем полученное значение в каналы текстуры.
    love_Canvases[1] = vec4(z_b / 2., 0.0, 0.0, 1.0);
    //love_Canvases[1] = vec4(depthNormalized, 0.0, 0.0, 1.0) * 10.;
    love_Canvases[0] = vec4(finalColor, 1.0);
    //love_Canvases[1].r = (1. - correctDist / 1000.);

    //love_Canvases[1] = vec4((1. - correctDist / 1000.));
}

#endif
