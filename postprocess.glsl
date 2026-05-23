uniform vec3 u_palette[4];
extern Image u_depthWalls;
extern Image u_depthMenori;

const float bayer[16] = float[](
        0.0 / 16.0, 8.0 / 16.0, 2.0 / 16.0, 10.0 / 16.0,
        12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0, 6.0 / 16.0,
        3.0 / 16.0, 11.0 / 16.0, 1.0 / 16.0, 9.0 / 16.0,
        15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0, 5.0 / 16.0
    );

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

    return color + quantized * 0.01;
}

vec4 effect(vec4 color, Image tex, vec2 texture_coords, vec2 screen_coords) {
    //varying vec2 VaryingTexCoord;
    // 1. Получаем цвет модели
    // vec4 modelColor = Texel(MainTex, VaryingTexCoord.xy);

    // 2. Получаем глубину стены (красный канал)
    //    Координаты для depthTex: используем vTexCoord, т.к. модель рисуется на весь экран
    //float wallDepth = Texel(u_depthTex, vTexCoord).r;

    // 3. Рассчитываем линейную глубину модели
    //float near = 0.5;
    //float far = 1024.0;
    //float z_ndc = gl_FragCoord.z * 2.0 - 1.0;
    //float modelDepth = (2.0 * near * far) / (far + near - z_ndc * (far - near));

    // 4. Отсечение по глубине (ПРОВЕРЬТЕ wallDepth)
    // Если модель дальше стены (wallDepth) — отбрасываем пиксель.
    // Если wallDepth для пустых областей = 0, условие не сработает.
    //if (modelDepth > wallDepth * 800.0) discard;

    // 5. Записываем цвет в первый холст, а глубину (для отладки) — во второй
    //love_Canvases[0] = //modelColor;
    //    love_Canvases[1] = //vec4(1. - modelDepth / 8.0, 0.0, 0.0, 1.0);

    vec4 depthWallsColor = Texel(u_depthWalls, VaryingTexCoord.xy);
    //(1−a)×1000
    vec4 depthMenoriColor = Texel(u_depthMenori, VaryingTexCoord.xy);
    //vec4 wallsColor = Texel(u_walls, VaryingTexCoord.xy);
    //vec4 menoriColor = Texel(u_menori, VaryingTexCoord.xy);
    vec3 texturecolor = Texel(tex, texture_coords).rgb;
    // float dist = depthMenoriColor.r;

    if (depthMenoriColor.x > depthWallsColor.x) {
        // float dist = depthWallsColor.r; //(1.0 - depthWallsColor.r) * 1000.;
        // dist = (1.0 - depthMenoriColor.r) * 600.;
    }

    texturecolor = quantize4(texturecolor);
    //texturecolor = dither(texturecolor, dist, love_PixelCoord / 3.);

    texturecolor.r += depthWallsColor.r / 100.;
    texturecolor.r += depthMenoriColor.r / 99.;
    return vec4(texturecolor, 1.);
}
