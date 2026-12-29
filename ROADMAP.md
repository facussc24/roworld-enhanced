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

## Fase 2 — Completada y en `main`

### Módulo 1 · Configuración Centralizada + Bilingüe ES/EN + Checklist de Publicación
- [x] **`src/shared/Data/GameConfig.luau`**: punto único para configurar nombre del juego, `UNIVERSE_ID`, `ADMIN_USER_IDS`, IDs de Developer Products cosméticos propios y créditos AGPL-3.0.
- [x] **`PUBLISH_CHECKLIST.md`**: guía paso a paso para publicar en Roblox + auditoría de assets de terceros (audio/música/íconos de RoWorld/BedWars/Rodrigo Flores) que conviene reemplazar antes del lanzamiento público.
- [x] **`src/shared/Data/Locale.luau`**: localización automática Español (`es`) / Inglés (`en`) usando `LocalizationService.RobloxLocaleId`, integrada en Pings, Emotes, Misiones, Cofres de Mérito y Timelapse.

### Módulo 2 · UI de Cofres de Mérito Gratis y Fair Play en `Locker` y `Arsenal`
- [x] **`src/client/UI/Locker.luau`**: bloque de **Cofre de Mérito Gratis** con barra de progreso (`pts / 100`), contador semanal (`X/2 esta semana`), botón **"Abrir Cofre Gratis"** conectado a `session:open_merit_crate()` y aviso de recompensa (Stars / Bandera / Cosmético).
- [x] **`src/client/UI/Arsenal.luau`**: oculta ítems desactivados por Fair Play (`reload2x`) y muestra estado **Gratis (Juego Justo)** en todas las armas/herramientas de combate.

### Módulo 3 · Misiones Diarias (Retención D1/D7)
- [x] **`src/shared/Data/DailyQuests.luau`**: 3 misiones diarias rotativas deterministas por día UTC (conquistas, ciudades, pings tácticos, supervivencia, puertos, victorias, nukes) que otorgan **Stars + puntos de Mérito**.
- [x] **Protocolo (`Protocol.luau`)**: `OP.QUESTS = 49`, `OP.CLAIM_QUEST = 50`, `OP.QUEST_CLAIMED = 51`.
- [x] **Servidor (`Purchases.luau`, `MatchServer.luau`, `ServerMain.luau`)**: persistencia dentro del mismo `Record` de `Purchases` (`daily_day`, `daily_prog`, `daily_claimed`), progreso validado en servidor y reclamo atómico.
- [x] **Cliente (`Session.luau`, `src/client/UI/QuestsPanel.luau`, `UIRoot.luau`)**: botón compacto de **Misiones Diarias** con badge de recompensa lista + panel limpio para seguir progreso y reclamar.

### Módulo 4 · Timelapse Animado del Mapa + Tarjetas MVP en `GameOver`
- [x] **`src/client/Map/MapTimelapse.luau`**: grabador en RAM de snapshots reducidos (`128×64` cada ~8 s, tope 150 cuadros, < 2.4 MB) + cálculo de **premios MVP** (*Mayor Conquistador*, *Escudo SAM*, *Imperio más Rico*, *Dominio Territorial*).
- [x] **`src/client/UI/TimelapseView.luau` + `src/client/UI/GameOver.luau`**: reproductor `EditableImage` pixelado dentro de la pantalla de fin de partida (Play/Pause, velocidad `1x`/`2x`, barra de línea de tiempo) + fila de tarjetas MVP.

---

## Fase 3 — Propuestas Aprobadas (Backlog Listo para Desarrollar)

Todas respetan el **mapa plano clásico intacto** y la regla **100% Juego Justo (Cero Pay-to-Win)**:

### 1. Sistema de Recompensa sobre el Líder (*Bounty*) y Anti-Snowball Natural *(Completada en `main`)*
- [x] **Especificación completa en [`docs/BOUNTY_SYSTEM_SPEC.md`](./docs/BOUNTY_SYSTEM_SPEC.md)**.
- [x] **Bounty de Hegemonía (25% / 38% / 50%) + Mini-Bounty de Traidor (90 s):** pago por desgaste en vivo (40% oro) + gran pago de derrocamiento (60% oro + Stars + Fragmentos de Cofre) repartido proporcionalmente entre los Top 3 contribuidores (>= 15% daño, sin *kill-steal*).
- [x] **Premio *"Rey Intocable"* para el líder perseguido:** si aguanta 120 s seguidos con Bounty activo o gana la partida, cobra +20% oro, +600 Stars y +15 Fragmentos de Cofre (una vez por tier).
- [x] **Anti-abuso:** *high-water mark* contra farmeo de frontera, exclusión de aliados/equipo, tope de oro por partida (`4M`), mínimo 4 min reales y 50% en Solo.
- [x] **Archivos implementados:** `src/shared/Core/SimBounty.luau`, `Ev.luau`, `Sim.luau`, `SimState.luau`, `SimStructures.luau`, `SimNukes.luau`, `SimArsenal.luau`, `GameState.luau`, `Stars.luau`, `FairCrates.luau`, `DailyQuests.luau`, `Locale.luau`, `NameLayer.luau`, `Leaderboard.luau`, `UICtx.luau`, `UIRoot.luau`, `UIInteract.luau`, `tests/sim_bounty.luau`.
- [x] **Claridad de UX:** textos visibles al jugador renombrados de *"Mérito"* a **Fragmentos de Cofre** (`Crate Shards` en inglés) manteniendo compatibilidad total con los datos guardados.

### 2. Logros Difíciles (*Achievements*) con Cosméticos Exclusivos NO Comprables
- [ ] Catálogo `src/shared/Data/Achievements.luau` con logros de habilidad pura (imposibles de comprar con Robux):
  - *David vs Goliat* (derrocar al #1 teniendo < 10% del mapa), *Cúpula de Hierro* (interceptar 8 nukes en 1 partida), *Intocable* (ganar sin perder ciudades), *Relámpago* (5 conquistas en < 3 min), *Final Boss* (ganar con Bounty Nivel 3 activo).
- [ ] Recompensan títulos, íconos y emotes exclusivos de prestigio real persistidos en `Purchases.luau`.

### 3. Racha de 7 Días de Log-in *(Completada en `main`)* + Rango de Comandante *(Post-lanzamiento)*
- [x] **Racha diaria de 7 días** (`src/shared/Data/DailyStreak.luau`, `Protocol.OP` `52..54`, `Purchases.claim_streak`, `ServerMain`, `Session`, tira visual de 7 días dentro de `QuestsPanel.luau`, `tests/daily_streak.luau`): Stars crecientes del Día 1 al 6 (`500` → `2.000`) y **2.500 Stars + 50 Fragmentos de Cofre** el Día 7 (retención D7 sin Pay-to-Win, cero llamadas extra a DataStore).
- [ ] Progresión de Rango de Comandante estético visible junto al nombre (Recluta → Emperador) basada en victorias reales.

### 7. Blindaje de Producción, Robux y Guía de Merge *(Completada en `main`)*
- [x] **`src/shared/Data/GameConfig.luau`** conectado a `Products.luau`, `Subscription.luau`, `AdminCheck.luau`, `ServerMain.luau`, `Purchases.luau`, `Locker.luau`, `CrateButton.luau`, `TitleScreen.luau`, `HelpOverlay.luau` y `UICtx.luau`.
- [x] Neutralización automática de IDs de Developer Products y Subscription del repositorio original (`USE_UPSTREAM_IDS = false`) + bloqueo estricto de ofertas P2W (`starter_pack`, `takeover`, `reload2x`, unlocks de combate) bajo `GameConfig.FAIR_PLAY = true`.
- [x] **`MERGE_GUIDE.md`**: guía paso a paso para fusionar con los cambios locales en casa y publicar en Roblox hoy mismo.
- [x] **Auditoría estática de estabilización:** `51/51` archivos `.luau` con `0` errores, `54/54` opcodes únicos (`43..54` cableados cliente+servidor), `71/71` claves bilingües ES/EN validadas y `MapSurface.luau` 100% intacto.

### 4. Mutadores / Eventos Especiales de Lobby (Votables o Rotativos)
- [ ] Modificadores opcionales por sala sin ensuciar el mapa base:
  - **Modo Blitz (6 min):** economía y expansión aceleradas para partidas rápidas en celular.
  - **Guerra Fría:** 0 nukes primeros 5 min → luego nukes a mitad de precio.
  - **Rey de la Colina:** ciudad dorada neutral central; aguantarla 2 min seguidos gana la partida.

### 5. Clanes con Tag en el Mapa (`[TAG]`) + Ranking Semanal
- [ ] Creación/unión a Clanes con tag de 2–4 letras visible junto al nombre en `NameLayer` y tabla semanal de Clanes por victorias/conquistas (100% estético y social, cero stats extra).

### 6. Modo Espectador "Cámara de Acción" + Avisos de Racha en Vivo
- [ ] Banners compactos en momentos épicos (*"¡Doble Conquista!"*, *"¡Derrocaste al Rey!"*, *"¡Sobreviviste a una Nuke!"*).
- [ ] Botón **"Seguir Acción / Seguir al #1"** en modo espectador que enfoca suavemente las mayores guerras o lanzamientos de nukes (ideal para espectadores y creadores de contenido).

---

## Checklist de Pruebas en Roblox Studio (En Casa)
1. Abrir el proyecto con Rojo: `rojo serve default.project.json` y conectar el plugin de Rojo en Roblox Studio.
2. **Solo Match:**
   - Verificar que todas las armas del Arsenal (`Mega Nuke`, `Scattershot`, `Artillery`, `Airfield`, `Railgun`, `Reinforcements`) estén disponibles sin pagar y `Rapid Reload` no aparezca como ventaja.
   - Probar **`◎ Pings [G]`** y teclas `1`–`4` sobre el mapa + los 4 emotes rápidos.
   - Disparar **Artillery**, **Airstrike** (confirmar silueta de bombardero bimotor con alas, cola y doble estela) y **Railgun** (haz cian + anillos Mach + *trauma shake*).
   - Acercar zoom (`>= 5x`) sobre City, Factory, SAM, Defense Post y Silo para verificar micro-vida (y alejar para confirmar 0 ruido visual).
   - Terminar una partida (o forzar fin en Studio) para ver el **Timelapse del mapa + premios MVP** en `GameOver`.
3. **Locker, Racha de 7 Días & Misiones Diarias:**
   - Abrir **Locker** y revisar pestañas `Skins`, `Flags`, `Nuke FX`, `Conquista` + barra de **Cofre Gratis (Fragmentos de Cofre)**.
   - Abrir **Misiones Diarias** (`★ Misiones`), reclamar **Día 1** de la Racha de 7 Días y confirmar rotación de 3 misiones + botón de reclamo.
4. **Bounty & Anti-Snowball:**
   - Correr `.bin/lune run tests/sim_bounty.luau` y `.bin/lune run tests/daily_streak.luau` (si tenés Lune) y validar el badge `◎` en mapa + chip en Leaderboard en Studio.
5. **Antes de publicar a Producción:** revisar `src/shared/Data/GameConfig.luau`, `MERGE_GUIDE.md` y `PUBLISH_CHECKLIST.md`.
