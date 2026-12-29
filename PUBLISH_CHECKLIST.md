# Antes de publicar Conquistia

Todo lo que cambia va en **`src/shared/Data/GameConfig.luau`**. No hay que buscar números por el resto del código.

## 1. Subirlo en privado
- [ ] Armar la versión de publicar: `node armador/armar.js Conquistia.rbxlx publicar` (sin herramientas de prueba).
- [ ] Studio: File → Publish to Roblox → juego nuevo, **privado**.
- [ ] Copiar el número de universo en `GameConfig.UNIVERSE_ID`.
- [ ] Game Settings → Security: permitir el acceso de Studio a los servicios (guardado).
- [ ] 50 jugadores por servidor.

## 2. Robux: un solo producto
- [ ] Crear el producto "Rainbow territory", 199 Robux, y poner su número en `GameConfig.PRODUCT_IDS.skin_rainbow`.
      Hasta entonces la tienda dice "ROBUX · SOON" y no cobra nada.
- [ ] Comprarlo una vez de verdad y salir y volver a entrar: tiene que seguir puesto.
- No se venden cajas al azar, armas ni ventajas (`GameConfig.FAIR_PLAY`). Prenderlas es una decisión, no un olvido.

## 3. Imágenes y sonidos
- [x] Sonidos y música: ya son de las bibliotecas libres de Roblox (los del original eran privados y no sonarían).
- [ ] Subir las banderas y poner `FLAGS_READY = true` en `Data/Cosmetics.luau`. Mientras, están escondidas.
- [ ] **18 imágenes son privadas de RoWorld y NO se ven** (la consola dice "Requester does not have permission"). Hay que subir las nuestras y
      cambiar el número:
      - `Assets/MapFx.luau` (1): la explosión de las bombas, el fuego, el humo y la bandera al conquistar. Dibujo: `assets/map_fx/map_fx.png`.
      - `Assets/CrateArt.luau` (8): los brillos detrás de los botones del menú. Dibujos: `assets/crate/*.svg` (falta alguno: rehacer).
      - `Assets/ArsenalMaps.luau` (1): el fondo de las vistas previas del Arsenal. Se genera con `tools/assets/make_arsenal_maps.py`.
      - `Assets/Flags.luau` y `ShopFlags.luau` (8): las banderas; ya están escondidas.
      Ojo: `ContentProvider:PreloadAsync` dice que cargan aunque no tengan permiso; hay que mirar la consola jugando.
- [ ] El resto de los íconos se carga desde la cuenta de RoWorld: se ven, pero desaparecen si los borran.
- [ ] Ícono, miniatura y descripción propios.

## 4. Reglas
- [ ] Cuestionario de contenido de Roblox contestado con la verdad (guerra, bombas; sin azar pago).
- [ ] Licencia AGPL: el código de la versión publicada tiene que estar en `GameConfig.SOURCE_REPO`, y el crédito a OpenFront a la vista.

## 5. Probar con personas, en un teléfono de verdad y con dos cuentas a la vez.
