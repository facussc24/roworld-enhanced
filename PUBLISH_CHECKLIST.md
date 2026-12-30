# Antes de publicar Conquistia

Las casillas marcadas reflejan la versión anterior según las notas del 29/12/2026. Esta actualización se armó localmente el 30/12/2026. Todavía falta probarla en Roblox.

La configuración de publicación va en **`src/shared/Data/GameConfig.luau`**. No hay que buscar números por el resto del código.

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
- [x] Ícono, miniatura (`assets/portada`, hechos con `armador/portada.py`), descripción y género Estrategia: puestos el 29/12/2026.
- [x] Galería: 6 fotos del juego (`assets/portada`). El texto alternativo no puede nombrar bombas sobre un lugar real: el filtro lo rechaza y no se guarda ninguna foto.
- [x] Miniatura de la página de inicio de Roblox (va aparte de la galería): una sola hasta tener 1.000 jugadores por día.
- [ ] Tráiler (`assets/portada/video`): subido el 29/12/2026, en revisión (hasta 48 horas). Si lo rechazan, se vuelve a subir en Creator Dashboard > el juego > Configurations > Places > Videos. Roblox lo revisa; 3 subidas por mes.

## 4. Reglas
- [x] **Público desde el 29/12/2026** para mayores de 16 (contestadas las dos preguntas iniciales: No y No).
- [ ] Para menores de 16 Roblox pide ([regla oficial](https://create.roblox.com/docs/production/publishing/kids-and-select)): cuenta con la edad verificada con documento (o cara, si es menor de 18), verificación en dos pasos,
      cuestionario de contenido completo (guerra, bombas; sin azar pago), una tarifa reembolsable por juego o suscripción Plus/Premium de 2 meses, y 100 partidas de jugadores activos de más de 16 en 60 días.
- [ ] Licencia AGPL: el código de la versión publicada tiene que estar en `GameConfig.SOURCE_REPO`, y el crédito a OpenFront a la vista.

## 5. Probar con personas, en un teléfono de verdad y con dos cuentas a la vez.

- [ ] Verificar el archivo con el comando de README. Hacer la prueba en un entorno de prueba y conservar la versión anterior para poder volver atrás.
- [ ] En el teléfono, comprobar que entren las tres opciones. En Solo cambiar mapa y dificultad, terminar una partida y volver al menú. Comprobar que la tarjeta de rango abra y cierre.
- [ ] Con dos cuentas, entrar a Multiplayer en el mismo servidor. Probar todos contra todos y equipos. Verificar nombres, contador de personas, aviso de bots, cancelación de cola y grupo.
- [ ] Entrar a Competitive desde las dos cuentas. Confirmar World, súper y armas avanzadas. Revisar que una sala casual llena no mande a World.
- [ ] En Competitive con una cuenta y bots, verificar que diga Practice y que el Elo no cambie aunque ganes. La carrera por estrellas sigue aparte.
- [ ] Con dos cuentas fuera de un grupo, verificar el filtro HUMANS. Jugar más de un minuto, dar dos órdenes válidas por cuenta separadas por 10 segundos y conquistar terreno de la otra persona. Al abandonar una cuenta, verificar los dos puntajes y volver a entrar en un servidor nuevo. Ver [casos de Elo](./docs/elo.md).
- [ ] Probar un puerto súper desde el mar, el ataque dirigido y una bomba contra un aliado. Revisar el mapa, los íconos y la consola en el cliente real.
- [ ] Ganar estrellas, equipar una skin, salir y volver. Confirmar saldo, rango y equipamiento. Studio usa un almacén distinto con sufijo _studio.
- [ ] Revisar el producto Rainbow y el flujo de recibos en Roblox antes de dar la tienda por validada. Una compra real consume Robux.
- [ ] Tras aprobar las pruebas, actualizar la experiencia correcta y verificarla en un servidor nuevo. Evitar mezclar servidores de versiones distintas durante las pruebas de colas.
