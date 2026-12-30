# Conquistia

Juego de conquista de territorio para Roblox. Es una versión modificada de **RoWorld** (`lukechatton/roworld`), que a su vez
es una versión modificada de **OpenFront** (© OpenFront and Contributors). Licencia **GNU AGPL v3.0** ([LICENSE](./LICENSE),
[NOTICE.md](./NOTICE.md)).

## Qué tiene que RoWorld no tiene
- **Solo** permite elegir mapa y dificultad para jugar contra la computadora con reglas Classic.
- **Multiplayer** ofrece todos contra todos o equipos con reglas Classic en salas públicas.
- **Competitive** tiene su propia cola en World con edificios súper, coaliciones y armas avanzadas. El [Elo competitivo](./docs/elo.md) depende del combate real entre personas. Las estrellas son progreso de carrera.
- En los dos modos online se ven los lugares reservados antes de entrar. En la sala se ve cuánta gente llegó. Al terminar la cuenta, los bots completan los lugares libres aunque haya una sola persona.
- **Partida** con ataques dirigidos, regiones con nombre, prórroga y metas cortas para el jugador nuevo. The Ring y Eight Realms son mapas propios.
- **Con otros jugadores:** avisos en el mapa (atacar, defender, bomba, tregua) y gestos sobre tu nación.
- **Aspecto:** el mapa plano clásico, con efectos propios para artillería, cañón de riel, bombardero y bombas; edificios con vida
  al acercar la cámara; repetición de la partida y rango al final.
- **Juego justo:** todas las armas son iguales para todos. No se vende poder, no hay cajas al azar ni premios por entrar cada día.
  Las skins y los efectos se compran con estrellas ganadas jugando; una sola skin (arcoíris) es de Robux.

## Configurar y armar
- Todo lo que cambia al publicar está en **`src/shared/Data/GameConfig.luau`** (nombre, número de universo, productos, enlace al código).
- Sin programas extra: `node armador/armar.js salida.rbxlx publicar` (sin herramientas de prueba) o sin `publicar` (para probar en Studio).
- Con Rojo: `rojo build release.project.json -o juego.rbxlx`.
- Antes de publicar: [PUBLISH_CHECKLIST.md](./PUBLISH_CHECKLIST.md).

Los cambios nuestros están marcados `CAMBIO PROPIO` en el código.

## Pruebas locales

Desde la raíz, con Node y Lune, se puede armar y revisar el lugar sin abrir Studio. Cada prueba corre en un proceso separado.

```sh
node armador/armar.js Conquistia.rbxlx publicar
lune run armador/verificar.luau Conquistia.rbxlx
lune run tests/conquistia_menu.luau
lune run tests/competitive_elo.luau
lune run tests/competitive_match.luau
lune run tests/classic_mode.luau
lune run tests/lobbies.luau
lune run tests/quick_play.luau
lune run tests/conquistia_release.luau
lune run tests/uiscreens_logic.luau
```

El argumento `publicar` solo genera el archivo local. El verificador vuelve a leerlo, compara los scripts con `src` y rechaza herramientas de desarrollo.
