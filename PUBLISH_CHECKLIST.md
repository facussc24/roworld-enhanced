# Antes de publicar Conquistia

Todo lo que cambia va en **`src/shared/Data/GameConfig.luau`**. No hay que buscar números por el resto del código.

## 1. Subirlo en privado
- [x] Armar la versión de publicar: `node armador/armar.js Conquistia.rbxlx publicar` (sin herramientas de prueba).
- [x] Subido en privado el 29/12/2026: universo 10797157970, lugar 112099216600256. Para actualizar: abrir el archivo armado, Archivo → Publicar como → Conquistia → Reemplazar.
- [x] **Seguridad → "Permitir API de malla/imagen" prendido. Sin eso el mapa no se dibuja** (se ve un ajedrez de colores). En un archivo local anda igual, así que solo se nota después de subir.
- [x] Copiar el número de universo en `GameConfig.UNIVERSE_ID`.
- [ ] Game Settings → Security: permitir el acceso de Studio a los servicios (guardado).
- [x] 50 jugadores por servidor.

## 2. Robux: un solo producto
- [x] Creado el producto "Rainbow territory", 199 Robux (3755728327), y puesto su número en `GameConfig.PRODUCT_IDS.skin_rainbow`.
      Hasta entonces la tienda dice "ROBUX · SOON" y no cobra nada.
- [ ] Comprarlo una vez de verdad y salir y volver a entrar: tiene que seguir puesto.
- No se venden cajas al azar, armas ni ventajas (`GameConfig.FAIR_PLAY`). Prenderlas es una decisión, no un olvido.

## 3. Imágenes y sonidos
- [x] Sonidos y música: ya son de las bibliotecas libres de Roblox (los del original eran privados y no sonarían).
- [ ] Subir las banderas y poner `FLAGS_READY = true` en `Data/Cosmetics.luau`. Mientras, están escondidas.
- [x] Explosiones, brillos del menú y fondo del Arsenal: subidas a nuestra cuenta (29/12/2026). Los dibujos están en `assets/propias` y se
      rehacen con `armador/imagenes.py`. Las banderas (8 láminas privadas de RoWorld) siguen escondidas.
      Ojo: `ContentProvider:PreloadAsync` dice que una imagen carga aunque no tengamos permiso; hay que mirar la consola jugando.
- [ ] El resto de los íconos se carga desde la cuenta de RoWorld: se ven, pero desaparecen si los borran.
- [ ] Ícono, miniatura y descripción propios.

## 4. Reglas
- [ ] Cuestionario de contenido de Roblox contestado con la verdad (guerra, bombas; sin azar pago).
- [ ] Licencia AGPL: el código de la versión publicada tiene que estar en `GameConfig.SOURCE_REPO`, y el crédito a OpenFront a la vista.

## 5. Probar con personas, en un teléfono de verdad y con dos cuentas a la vez.
