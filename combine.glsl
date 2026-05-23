//combine

uniform Image MainTex;
uniform Image u_depthWalls;
uniform Image u_depthMenori;
uniform Image u_walls;
uniform Image u_menori;

void effect() {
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
    vec4 depthMenoriColor = Texel(u_depthMenori, VaryingTexCoord.xy);
    vec4 wallsColor = Texel(u_walls, VaryingTexCoord.xy);
    vec4 menoriColor = Texel(u_menori, VaryingTexCoord.xy);

    if (depthMenoriColor.a > 0. && depthMenoriColor.x <= depthWallsColor.x) {
        love_Canvases[0] = menoriColor; //depthMenoriColor * 100. + menoriColor * 0.01; //menoriColor;
    } else {
        love_Canvases[0] = wallsColor; //depthWallsColor * 100. + wallsColor * 0.01; //wallsColor;
    }
}
