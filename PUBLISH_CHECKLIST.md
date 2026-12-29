# Checklist de Publicación en Roblox — RoWorld Enhanced

Esta guía resume todo lo que conviene revisar antes de publicar tu experiencia públicamente en Roblox.

## 1. Configuración de Tu Experiencia (`src/shared/Data/GameConfig.luau`)
- [ ] Cambiá `GameConfig.GAME_NAME`, `GameConfig.TITLE_WORDMARK` y `GameConfig.SOURCE_REPO` si corresponde.
- [ ] Poné tu `GameConfig.UNIVERSE_ID` (desde Creator Dashboard).
- [ ] Agregá tu Roblox `UserId` en `GameConfig.ADMIN_USER_IDS`.
- [ ] Confirmá que `GameConfig.USE_UPSTREAM_IDS = false` y `LobbyHttp.ENABLED = false` (ya vienen así por defecto: neutralizan IDs ajenos y usan `MemoryStoreService` gratuito de Roblox sin servidores externos).

## 2. Monetización 100% Justa (Developer Products Cosméticos)
Por seguridad (`GameConfig.USE_UPSTREAM_IDS = false`), los IDs originales de `src/shared/Data/Products.luau` y `Subscription.luau` quedan automáticamente en `0` / `""` (ocultos sin errores) hasta que cargues los tuyos:
- [ ] Creá tus propios **Developer Products** en Creator Dashboard → Monetization (solo cosméticos: `crate`, `crate_first`, `crate3`, `crate10`, opcionalmente `unlock_stars2x` y productos de tienda de banderas).
- [ ] Pegá tus nuevos IDs en `GameConfig.PRODUCT_IDS` (y si creás suscripción mensual, tu `"EXP-..."` en `GameConfig.SUBSCRIPTION_ID`).
- [ ] Verificá que `GameConfig.FAIR_PLAY = true` y `Arsenal.FAIR_PLAY = true` sigan activos (todas las armas gratis para todos; `starter_pack`, `takeover` y `reload2x` bloqueados).

## 3. Auditoría de Assets y Derechos de Autor (Muy Importante)
La licencia **GNU AGPL v3.0** cubre el **código fuente**, pero ciertos **assets multimedia** del repo original de RoWorld pertenecen a terceros o a su estudio y conviene reemplazarlos antes de lanzar a producción:
- [ ] **Audio / Música (`src/shared/Assets/Soundtrack.luau`, `AudioExtra.luau`, `AudioUI.luau`):**
  - El soundtrack de Rodrigo Flores y los sonidos marcados como `BedWars` / `Airship BedWars` (`AudioExtra`) deben reemplazarse por sonidos libres de derechos o del Roblox Creator Store oficial.
- [ ] **Branding / Ícono del Juego (`assets/branding/`):**
  - Crear tu propio ícono, logo y miniaturas en Creator Dashboard.
- [ ] **Mapas (`src/shared/Data/Maps/`, `src/server/MapData/`) y Banderas de países (`assets/flags/`):**
  - Están basados en **Natural Earth / NOAA** y **Wikimedia Commons** (dominio público) — son seguros de usar manteniendo la atribución.
- [ ] **Cumplimiento AGPL v3.0:**
  - Mantener el archivo `LICENSE`, los créditos en pantalla (`GameConfig.CREDITS_LINE`) y el código fuente accesible bajo AGPL v3.0.

## 4. Configuración de la Experiencia en Roblox Studio / Creator Dashboard
- [ ] Habilitar **Studio Access to API Services** (Game Settings → Security) para probar `DataStoreService` y `MemoryStoreService`.
- [ ] Configurar **MaxPlayers** del place acorde a tus lobbies (ej. 50 jugadores).
- [ ] Probar en Studio con 2 clientes locales (Server + 2 Players) la Racha de 7 Días, Pings Tácticos (`G`), Emotes, Misiones Diarias, Cofres Gratis (Fragmentos de Cofre), Bounty y Timelapse de `GameOver`.
- [ ] Si tenés Lune en tu PC, ejecutar `.bin/lune run tests/sim_bounty.luau` y `.bin/lune run tests/daily_streak.luau`.
- [ ] Para fusionar con tus cambios locales en casa, seguir [`MERGE_GUIDE.md`](./MERGE_GUIDE.md).
