# Checklist de Publicación en Roblox — RoWorld Enhanced

Esta guía resume todo lo que conviene revisar antes de publicar tu experiencia públicamente en Roblox.

## 1. Configuración de Tu Experiencia (`src/shared/Data/GameConfig.luau`)
- [ ] Cambiá `GameConfig.GAME_NAME` al nombre definitivo de tu juego.
- [ ] Poné tu `GameConfig.UNIVERSE_ID` (desde Creator Dashboard).
- [ ] Agregá tu Roblox `UserId` en `GameConfig.ADMIN_USER_IDS`.
- [ ] Confirmá que `LobbyHttp.ENABLED = false` en `src/server/Lobbies/LobbyHttp.luau` (ya viene en `false` para usar `MemoryStoreService` gratuito de Roblox sin servidores externos).

## 2. Monetización 100% Justa (Developer Products Cosméticos)
Los IDs originales de `src/shared/Data/Products.luau` pertenecen a la experiencia de RoWorld original y **no funcionarán** en tu juego.
- [ ] Creá tus propios **Developer Products** en Creator Dashboard → Monetization (solo cosméticos: `crate`, `crate_first`, `crate3`, `crate10` y, si usás tienda diaria de banderas, tus productos de banderas).
- [ ] Pegá tus nuevos IDs en `GameConfig.PRODUCT_IDS`.
- [ ] Verificá que `Arsenal.FAIR_PLAY = true` siga activo (todas las armas gratis para todos, `reload2x` desactivado).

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
- [ ] Probar en Studio con 2 clientes locales (Server + 2 Players) los Pings Tácticos (`G`), Emotes, Misiones Diarias, Cofres por Mérito y Timelapse de `GameOver`.
