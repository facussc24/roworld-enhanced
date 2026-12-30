# Conquistia

Juego de conquista de territorio para Roblox. Es una versión modificada de **RoWorld** (`lukechatton/roworld`), que a su vez
es una versión modificada de **OpenFront** (© OpenFront and Contributors). Licencia **GNU AGPL v3.0** ([LICENSE](./LICENSE),
[NOTICE.md](./NOTICE.md)).

## Qué tiene que RoWorld no tiene
- **Partida:** ataque dirigido al lugar que tocás, regiones con nombre, mejoras para elegir (una de tres), coalición contra el que
  se escapa, final con *Overtime*, metas cortas para el jugador nuevo.
- **Modos:** Classic (lo justo), Competitive (todas las armas, mejoras y edificios súper), Double Gold, Sinking Bombs y Crown. **Mapas propios:** The Ring y Eight Realms.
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

## Asistente de PR con Claude
- En GitHub, configurá el secreto de Actions `ANTHROPIC_API_KEY` con tu clave de Anthropic.
- Opcionalmente, configurá la variable de Actions `ANTHROPIC_MODEL` con el ID de modelo habilitado en tu cuenta. Si no está definida, se usa `claude-opus-5-6` con esfuerzo alto.
- Al abrir o actualizar un PR, Claude comenta una revisión. Para pedir cambios y commits en el branch de un PR del repositorio, comentá `@claude` seguido de la instrucción. Solo la persona dueña del repositorio puede activar esa edición.

Los cambios nuestros están marcados `CAMBIO PROPIO` en el código.
