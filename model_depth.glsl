
//model
#ifdef PIXEL
varying vec2 vTexCoord;
uniform Image MainTex; // Автоматически получает текстуру модели
uniform Image u_depthTex; // Ваша текстура глубины

void effect() {
    //varying vec2 VaryingTexCoord;
    // 1. Получаем цвет модели
    vec4 modelColor = Texel(MainTex, VaryingTexCoord.xy);

    // 2. Получаем глубину стены (красный канал)
    //    Координаты для depthTex: используем vTexCoord, т.к. модель рисуется на весь экран
    float wallDepth = Texel(u_depthTex, vTexCoord).r;

    // 3. Рассчитываем линейную глубину модели
    float near = 0.5;
    float far = 1024.0;
    //64. * 64.; //1000.0;
    float z_ndc = gl_FragCoord.z * 2.0 - 1.0;
    float modelDepth = (2.0 * near * far) / (far + near - z_ndc * (far - near));

    float maxDistWorld = 1024.0; //8.;
    float modelDepthNormalized = clamp(modelDepth / maxDistWorld, 0.0, 1.0);
    love_Canvases[1] = vec4(gl_FragCoord.z / 2., 0.0, 0.0, 1.0) * 1.;

    // 4. Отсечение по глубине (ПРОВЕРЬТЕ wallDepth)
    // Если модель дальше стены (wallDepth) — отбрасываем пиксель.
    // Если wallDepth для пустых областей = 0, условие не сработает.
    //if (modelDepth > wallDepth * 800.0) discard;

    // 5. Записываем цвет в первый холст, а глубину (для отладки) — во второй
    love_Canvases[0] = modelColor;
    //love_Canvases[1] = vec4(1. - modelDepth / 1.0, 0.0, 0.0, 1.0);
}
#endif
