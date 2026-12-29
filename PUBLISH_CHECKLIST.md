# Checklist de Publicación en Roblox — RoWorld Enhanced

Esta guía resume todo lo que conviene revisar antes de publicar tu experiencia públicamente en Roblox.

## 1. Configuración de Tu Experiencia (`src/shared/Data/GameConfig.luau`)
- [ ] Cambiá `GameConfig.GAME_NAME`, `GameConfig.TITLE_WORDMARK` y `GameConfig.SOURCE_REPO` si corresponde.
- [ ] Poné tu `GameConfig.UNIVERSE_ID` (desde Creator Dashboard).
- [ ] Agregá tu Roblox `UserId` en `GameConfig.ADMIN_USER_IDS`.
- [ ] Confirmá que `GameConfig.USE_UPSTREAM_IDS = false` y `LobbyHttp.ENABLED = false` (ya vienen así por defecto: neutralizan IDs ajenos y usan `MemoryStoreService` gratuito de Roblox sin servidores externos).

## 2. Monetización 100% Justa (Developer Products Cosméticos + Cofres por Stars)
Por seguridad (`GameConfig.USE_UPSTREAM_IDS = false`), los IDs originales de `src/shared/Data/Products.luau` y `Subscription.luau` quedan automáticamente en `0` / `""` (ocultos sin errores) hasta que cargues los tuyos. Además, los jugadores gratuitos ahora pueden gastar **Stars** en **Cofres Cosméticos (`15.000 ★`)** y abrir **Cofres Gratis (100 Fragmentos de Cofre)** en el Locker:
- [ ] Creá tus propios **Developer Products** en Creator Dashboard → Monetization (solo cosméticos: `crate`, `crate_first`, `crate3`, `crate10`, opcionalmente `unlock_stars2x` para acelerar Stars cosméticas y productos de tienda de banderas).
- [ ] Pegá tus nuevos IDs en `GameConfig.PRODUCT_IDS` (y si creás suscripción mensual, tu `"EXP-..."` en `GameConfig.SUBSCRIPTION_ID`).
- [ ] Verificá que `GameConfig.FAIR_PLAY = true` siga activo (todas las armas gratis para todos; `starter_pack`, `takeover` y `reload2x` bloqueados).

## 3. CRÍTICO — Privacidad de Audio en Roblox (104 Audios Privados = Juego Mudo)
> **⚠️ BLOQUEADOR TÉCNICO EN ROBLOX:** Por la política de **Audio Privacy por UniverseId** de Roblox, los **104 `rbxassetid://` de audio** subidos por Snick Co. **NO cargan ni suenan** en una experiencia/Universe nuevo (`User is not authorized to access Asset`). Si publicás sin reemplazarlos, **el juego saldrá 100% mudo**.

Reemplazá al menos los ~15–20 SFX principales y 2–4 pistas de música con **audios públicos del Roblox Creator Store** o audios subidos desde tu cuenta/grupo y autorizados a tu `UniverseId`:
- [ ] `src/shared/Assets/Audio.luau` (**31** IDs: música principal + SFX core de guerra/nukes/ataques).
- [ ] `src/shared/Assets/AudioUI.luau` (**14** IDs: clic, hover, unlock, star_get, confirm, deny).
- [ ] `src/shared/Assets/AudioExtra.luau` (**26** IDs: cuenta regresiva, apertura de cofres, alertas).
- [ ] `src/shared/Assets/Soundtrack.luau` (**33** IDs: pistas musicales por estado de partida).
- [ ] **Branding / Ícono del Juego (`src/shared/Assets/Branding.luau`):** reemplazar `rbxassetid://81884831811669` (logo original de RoWorld) y el cofre voxel de `CrateModel.luau` cuando puedas, y crear tu propio ícono/miniaturas en Creator Dashboard.
- [ ] **Mapas (`src/shared/Data/Maps/`, `src/server/MapData/`) y Banderas (`assets/flags/`):** Natural Earth / NOAA y Wikimedia Commons (dominio público, seguros con atribución).
- [ ] **Cumplimiento AGPL v3.0:** mantener `LICENSE`, `NOTICE.md`, créditos en `HelpOverlay` y el código fuente público en `GameConfig.SOURCE_REPO`.

## 4. Configuración de la Experiencia en Roblox Studio / Creator Dashboard
- [ ] **Usar `release.project.json` para el build de producción** (excluye `src/client/Dev/**` para no publicar herramientas de diagnóstico a jugadores).
- [ ] Habilitar **Studio Access to API Services** (Game Settings → Security) para probar `DataStoreService` y `MemoryStoreService`.
- [ ] Configurar **MaxPlayers** del place acorde a tus lobbies (ej. 50 jugadores).
- [ ] Probar en Studio con 2 clientes locales (Server + 2 Players) la Racha de 7 Días, Pings Tácticos (`G`), Emotes, Misiones Diarias, Cofre Cosmético por `15.000 ★`, Cofres Gratis (Fragmentos de Cofre), Bounty y Timelapse de `GameOver`.
- [ ] Si tenés Lune en tu PC, ejecutar `.bin/lune run tests/sim_bounty.luau`, `.bin/lune run tests/daily_streak.luau` y `.bin/lune run tests/cosmetics.luau`.
- [ ] Para fusionar con tus cambios locales en casa, seguir [`MERGE_GUIDE.md`](./MERGE_GUIDE.md).
