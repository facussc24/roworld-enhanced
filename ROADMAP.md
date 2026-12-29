# Roadmap de Implementación — RoWorld Enhanced

Este documento registra **qué ya está hecho** y **qué se está implementando** en el repositorio `facussc24/roworld-enhanced`, pensado para que puedas continuar o testear todo desde tu otra notebook con Claude o Antigravity sin perder contexto.

---

## Fase 1 — Completada y en `main`
- [x] **Principios de Diseño y Lobbies Nativos (`3b38238`)**
  - `DESIGN_PRINCIPLES.md`: 100% Juego Justo (Cero P2W), monetización solo cosmética, cofres gratuitos exigentes estilo *League of Legends*, mapa plano original intacto.
  - `src/server/Lobbies/LobbyHttp.luau`: `LobbyHttp.ENABLED = false` por defecto (`MemoryStoreService` gratuito de Roblox).
- [x] **Fair Play + Cofres Gratuitos por Mérito (`1198af4`)**
  - `src/shared/Core/Defs.luau`, `src/shared/Data/Arsenal.luau`, `src/shared/Data/FairCrates.luau`, `src/server/Purchases.luau`, `src/server/Rewards.luau`, `src/server/ServerMain.luau`, `src/client/Session.luau`.
  - Acceso igualitario a todas las armas de combate (`Defs.UNLOCK_FAIR_ALL = 63`), `reload2x` desactivado.
  - Cofres por Mérito: 100 pts por cofre, tope 2/semana, mínimo 4 min reales de partida (55% Stars, 30% Banderas/Íconos, 15% Cosméticos/FX/Emotes).
- [x] **Pings Tácticos y Emotes Coleccionables (`600e722`)**
  - `src/shared/Data/Emotes.luau`, `src/shared/Net/Protocol.luau`, `src/server/MatchServer.luau`, `src/client/Map/PingLayer.luau`, `src/client/UI/PingWheel.luau`, `src/client/Map/MapView.luau`, `src/client/UI/UIRoot.luau`.
- [x] **Arsenal FX Exclusivos + Bombardero Airstrike Rediseñado (`649911c`)**
  - `src/client/Map/MapCamera.luau` (*trauma shake* armónico), `src/client/Map/FxLayer.luau` (Railgun beam + anillos Mach, fogonazo Artillery, triple impacto Airstrike), `src/client/Map/UnitLayer.luau` (avión bombardero bimotor con alas, motores, cola, sombra y doble estela blanca).
- [x] **Cosméticos de FX (`6659e63`)**
  - `src/shared/Data/Cosmetics.luau`, `src/shared/Core/GameState.luau`, `src/client/UI/Locker.luau`, `src/client/Map/FxLayer.luau`, `src/client/Map/UnitLayer.luau`.
  - Nuke FX (*Cero Absoluto*, *Plasma Azul*, *Pulso del Vacío*, *Supernova*) y Conquista FX (*Triunfo Dorado*, *Rayo Orbital + Corona*).
- [x] **Micro-vida en Estructuras por Zoom (`ba82e73`)**
  - `src/client/Map/StructureLayer.luau`: activado solo con `zoom >= 5.0` sobre `moving_overlay` (radar SAM, humo Factory, LED Silo listo, anillos al 100% y Level-Up).

---

## Fase 2 — En Curso (Plan Exacto para Continuar / Testear en Casa)

### Módulo 1 · Configuración Centralizada + Bilingüe ES/EN + Checklist de Publicación
- [ ] **`src/shared/Data/GameConfig.luau`**: punto único para configurar nombre del juego, `UNIVERSE_ID`, `ADMIN_USER_IDS`, IDs de Developer Products cosméticos propios y créditos AGPL-3.0.
- [ ] **`PUBLISH_CHECKLIST.md`**: guía paso a paso para publicar en Roblox + auditoría de assets de terceros (audio/música/íconos de RoWorld/BedWars/Rodrigo Flores) que conviene reemplazar antes del lanzamiento público.
- [ ] **`src/shared/Data/Locale.luau`**: localización automática Español (`es`) / Inglés (`en`) usando `LocalizationService.RobloxLocaleId`, integrada en Pings, Emotes, Misiones, Cofres de Mérito y Timelapse.

### Módulo 2 · UI de Cofres de Mérito Gratis y Fair Play en `Locker` y `Arsenal`
- [ ] **`src/client/UI/Locker.luau`**: bloque de **Cofre de Mérito Gratis** con barra de progreso (`pts / 100`), contador semanal (`X/2 esta semana`), botón **"Abrir Cofre Gratis"** conectado a `session:open_merit_crate()` y modal de revelación de recompensa (Stars / Bandera / Cosmético).
- [ ] **`src/client/UI/Arsenal.luau`**: ocultar ítems desactivados por Fair Play (`reload2x`) y mostrar estado **Desbloqueado Gratis (Juego Justo)** en todas las armas/herramientas de combate.

### Módulo 3 · Misiones Diarias (Retención D1/D7)
- [ ] **`src/shared/Data/DailyQuests.luau`**: 3 misiones diarias rotativas deterministas por día UTC (conquistas, ciudades, pings tácticos, supervivencia, puertos, victorias) que otorgan **Stars + puntos de Mérito**.
- [ ] **Protocolo (`Protocol.luau`)**: `OP.QUESTS = 49`, `OP.CLAIM_QUEST = 50`, `OP.QUEST_CLAIMED = 51`.
- [ ] **Servidor (`Purchases.luau`, `Rewards.luau`, `MatchServer.luau`, `ServerMain.luau`)**: persistencia dentro del mismo `Record` de `Purchases` (`daily_day`, `daily_prog`, `daily_claimed`), progreso validado en servidor y reclamo atómico.
- [ ] **Cliente (`Session.luau`, `src/client/UI/QuestsPanel.luau`, `UIRoot.luau`)**: botón compacto de **Misiones Diarias** con badge de recompensa lista + panel limpio para seguir progreso y reclamar.

### Módulo 4 · Timelapse Animado del Mapa + Tarjetas MVP en `GameOver`
- [ ] **`src/client/Map/MapTimelapse.luau`**: grabador en RAM de snapshots reducidos (`128×64` cada ~8 s, tope 150 cuadros, < 1.2 MB) + cálculo de **premios MVP** (*Mayor Conquistador*, *Escudo SAM*, *Imperio más Rico*, *Estratega*).
- [ ] **`src/client/UI/TimelapseView.luau` + `src/client/UI/GameOver.luau`**: reproductor `EditableImage` pixelado dentro de la pantalla de fin de partida (Play/Pause, velocidad `1x`/`2x`, barra de línea de tiempo) + fila de tarjetas MVP.

---

## Checklist de Pruebas en Roblox Studio (En Casa)
1. Abrir el proyecto con Rojo: `rojo serve default.project.json` y conectar el plugin de Rojo en Roblox Studio.
2. **Solo Match:**
   - Verificar que todas las armas del Arsenal (`Mega Nuke`, `Scattershot`, `Artillery`, `Airfield`, `Railgun`, `Reinforcements`) estén disponibles sin pagar y `Rapid Reload` no aparezca como ventaja.
   - Probar **`◎ Pings [G]`** y teclas `1`–`4` sobre el mapa + los 4 emotes rápidos.
   - Disparar **Artillery**, **Airstrike** (confirmar silueta de bombardero bimotor con alas, cola y doble estela) y **Railgun** (haz cian + anillos Mach + *trauma shake*).
   - Acercar zoom (`>= 5x`) sobre City, Factory, SAM, Defense Post y Silo para verificar micro-vida (y alejar para confirmar 0 ruido visual).
   - Terminar una partida (o forzar fin en Studio) para ver el **Timelapse del mapa + premios MVP** en `GameOver`.
3. **Locker & Misiones Diarias:**
   - Abrir **Locker** y revisar pestañas `Skins`, `Flags`, `Nuke FX`, `Conquista` + barra de **Cofre de Mérito Gratis**.
   - Abrir **Misiones Diarias** y confirmar rotación de 3 misiones + botón de reclamo al completar una.
4. **Antes de publicar a Producción:** revisar `src/shared/Data/GameConfig.luau` y `PUBLISH_CHECKLIST.md`.
