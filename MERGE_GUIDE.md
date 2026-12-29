# Guía de Merge y Lanzamiento — RoWorld Enhanced (`facussc24/roworld-enhanced`)

Esta guía está escrita específicamente para **fusionar este repo con los cambios locales de tu notebook en casa** (bugfixes, modos de juego y ajustes de economía hechos con Claude) y **publicar hoy mismo en Roblox** sin romper nada.

> **Base común:** este repositorio parte del import limpio `c43ade0` (snapshot de `lukechatton/roworld@c422466`, GNU AGPL v3.0).  
> **Invariantes verificadas (auditadas por 5 subagentes independientes `Gemini Neon` + 0 errores estáticos):**
> - `src/client/Map/MapSurface.luau` está **100% intacto** (mapa plano clásico).
> - **100% Juego Justo (Cero P2W):** `GameConfig.FAIR_PLAY = true`, `Arsenal.FAIR_PLAY = GameConfig.FAIR_PLAY`, todas las armas de combate gratis, `reload2x`, `starter_pack` y `takeover` bloqueados, y sumidero cosmético real de **Stars** (`Cofre Cosmético 15.000 ★` en `Locker` vía `OP.BUY_STAR_CRATE = 55`).
> - **Producción blindada:** `GameConfig.USE_UPSTREAM_IDS = false`, `LobbyHttp.ENABLED = false`, `ServerMain.PROD_UNIVERSE = GameConfig.UNIVERSE_ID` (`0`), `Subscription.id() = ""` hasta que cargues tus propios IDs en **`src/shared/Data/GameConfig.luau`**.
> - **⚠️ AUDIO PRIVACY EN ROBLOX:** Los **104 IDs de audio** en `Audio.luau`, `AudioUI.luau`, `AudioExtra.luau` y `Soundtrack.luau` pertenecen a Snick Co. y NO suenan en un Universe nuevo; ver [`PUBLISH_CHECKLIST.md`](./PUBLISH_CHECKLIST.md) §3 para cambiarlos antes de abrir al público.
> - **Build de producción:** usar `release.project.json` (no `default.project.json`) al publicar para excluir `src/client/Dev/**`.

---

## 1. Estrategia Rápida de Merge (para Claude / Git)

Si tu repo local en casa también parte de `lukechatton/roworld`:
```bash
git remote add enhanced https://github.com/facussc24/roworld-enhanced.git
git fetch enhanced
git checkout -b merge-launch
git merge enhanced/main --allow-unrelated-histories
```
*(Si preferís aplicar cambios manualmente o en paralelo con Claude, seguí las dos tablas de abajo.)*

---

## 2. Archivos 100% Nuevos (Drop-in — Cero Conflictos)

Estos **19 archivos** no existían en `lukechatton/roworld`; se pueden copiar directo sin riesgo de pisar trabajo previo:

| Capa | Archivo | Qué aporta |
|---|---|---|
| Shared Core | `src/shared/Core/SimBounty.luau` | Motor determinista del Sistema de Bounty (Hegemonía 25/38/50%, Traidor 90s, Rey Intocable 120s, anti-farmeo HWM, Top 3 sin *kill-steal*). |
| Shared Data | `src/shared/Data/GameConfig.luau` | **Único archivo de configuración** para lanzar a producción (Nombre, Wordmark, UniverseId, Admin UserIds, Product IDs cosméticos, Subscription ID, Fair Play). |
| Shared Data | `src/shared/Data/Locale.luau` | Localización bilingüe automática ES/EN (`LocalizationService.RobloxLocaleId`, 71 claves validadas). |
| Shared Data | `src/shared/Data/FairCrates.luau` | Cofres gratuitos estilo LoL (`100` Fragmentos de Cofre = 1 cofre, tope `2/semana`, `>= 4 min`). |
| Shared Data | `src/shared/Data/Emotes.luau` | Catálogo de Pings Tácticos (`attack`, `defend`, `nuke_warn`, `truce`) y Emotes coleccionables. |
| Shared Data | `src/shared/Data/DailyQuests.luau` | 3 Misiones Diarias deterministas por día UTC (incluye `dq_bounties`). |
| Shared Data | `src/shared/Data/DailyStreak.luau` | Racha de 7 Días de Login UTC (Stars Días 1–6 + `+50` Fragmentos de Cofre Día 7). |
| Client Map | `src/client/Map/PingLayer.luau` | Pings tácticos animados y burbujas de Emote sobre `RofrontMapLabels`. |
| Client Map | `src/client/Map/MapTimelapse.luau` | Grabador liviano (`128×64`, < 2.4 MB RAM) + cálculo de premios MVP. |
| Client UI | `src/client/UI/PingWheel.luau` | Rueda/barra de Pings (`[G]` + `1-4`) y Emotes rápidos. |
| Client UI | `src/client/UI/QuestsPanel.luau` | Modal unificado con **Racha de 7 Días** arriba + **3 Misiones Diarias** abajo (compacto para celular). |
| Client UI | `src/client/UI/TimelapseView.luau` | Reproductor `EditableImage` pixelado (Play/Pause, `1x`/`2x`) dentro de `GameOver`. |
| Tests | `tests/sim_bounty.luau` | Suite completa del Sistema de Bounty (8 bloques, snapshot/delta/Protocol/Stars/Quests). |
| Tests | `tests/daily_streak.luau` | Suite completa de la Racha de 7 Días + doble reclamo + rollover de Cofre Gratis. |
| Docs | `DESIGN_PRINCIPLES.md`, `ROADMAP.md`, `PUBLISH_CHECKLIST.md`, `MERGE_GUIDE.md`, `NOTICE.md`, `docs/BOUNTY_SYSTEM_SPEC.md` | Documentación de diseño, atribución AGPL-3.0, roadmap y lanzamiento. |

---

## 3. Archivos Modificados — Mapa de Conflictos para Claude

Agrupados según la probabilidad de solaparse con cambios locales de modos de juego / economía / bugfixes:

### A. Zona de Mayor Atención (donde es probable que tu repo local también haya tocado)
1. **`src/shared/Core/Sim.luau`** *(solo +8 líneas aditivas)*
   - Instala `SimBounty.install(Sim)` y `self:_init_bounty()`.
   - Llama `self:_bounty_tick()` cada 10 ticks en `Sim.step` **y** `Sim._step_profiled`.
   - Agrega `bounties = self:bounty_rows()` en `Sim.snapshot()`.
   - Llama `self:_bounty_on_eliminated(id, killer)` en `_eliminate` y `self:_bounty_on_game_over(w, reason)` en `_game_over`.
   - **Merge:** conservá tus cambios de modos/economía en `Sim.luau` y mantené estas 7 llamadas exactas.
2. **`src/shared/Core/SimState.luau`** *(+12 líneas)*
   - Fast-path `self._bounty_active_n = 0` y `self.bounty = {}` en `_init_state`.
   - Hook `O(1)` en `set_owner` (`if old ~= 0 and nw ~= 0 and self._bounty_active_n ~= 0 ...`) — **CRÍTICO:** debe vivir dentro de `SimState.set_owner` porque `SimAttacks.luau` cachea `local set_owner = SimState.set_owner`.
   - Hook `self:_bounty_on_traitor(traitor)` dentro de `end_alliance`.
3. **`src/shared/Core/Ev.luau`** & **`src/shared/Net/Protocol.luau`**
   - `Ev.BOUNTY = 35`, `Ev.COUNT = 36` + sub-códigos `BOUNTY_SET..BOUNTY_TRAITOR`.
   - `Protocol.OP` agrega `43..55` sin tocar `1..42`:
     - `43` `OPEN_MERIT_CRATE`, `44` `MERIT_CRATE_RESULT`
     - `45` `SEND_PING`, `46` `PING`
     - `47` `SEND_EMOTE`, `48` `EMOTE`
     - `49` `QUESTS`, `50` `CLAIM_QUEST`, `51` `QUEST_CLAIMED`
     - `52` `STREAK`, `53` `CLAIM_STREAK`, `54` `STREAK_CLAIMED`
     - `55` `BUY_STAR_CRATE` (gasta `15.000 ★` y responde por `OP.CRATE_RESULT`)
   - **Merge:** si en casa agregaste algún `Ev.*` o `Protocol.OP.*`, **renumerá sin colisiones** (no puede haber dos opcodes con el mismo número).
4. **`src/shared/Data/Stars.luau`**, **`src/shared/Data/Arsenal.luau`**, **`src/shared/Data/Products.luau`**, **`src/shared/Data/Subscription.luau`**
   - `Stars.luau`: añade línea `"bounty"` en `Stars.payout`, `Stars.sanitize`, y `Stars.Tracker` (50% en Solo, mínimo 4 min reales).
   - `Arsenal.luau`: `Arsenal.FAIR_PLAY = true`, `FAIR_KEYS`, `reload2x.fair_disabled = true`.
   - `Products.luau` & `Subscription.luau`: neutralizan IDs de Snick cuando `GameConfig.USE_UPSTREAM_IDS == false` y bloquean P2W cuando `GameConfig.FAIR_PLAY == true`.
   - **Merge:** si modificaste precios de Stars/economía en casa, mantené tus números de balance y conservá la capa `GameConfig` + `bounty` en `Stars`.
5. **`src/server/Purchases.luau`**, **`src/server/Rewards.luau`**, **`src/server/ServerMain.luau`**, **`src/server/MatchServer.luau`**
   - `Purchases.luau`: extiende el mismo `Record` de DataStore (`merit_pts`, `merit_week`, `merit_week_crates`, `daily_day`, `daily_prog`, `daily_claimed`, `streak_day`, `streak_last_day`) — **100% retrocompatible con perfiles viejos**.
   - `ServerMain.luau`: usa `GameConfig.UNIVERSE_ID`, maneja `OP` `43..54`, avisa con texto **Fragmentos de Cofre**.
   - `MatchServer.luau`: agrega `handle_ping`, `handle_emote`, cosméticos `nuke_fx` / `conquest_fx` y progreso de misiones por pings.
   - `LobbyHttp.luau`: `LobbyHttp.ENABLED = false`.
   - `AdminCheck.luau`: honra `GameConfig.ADMIN_USER_IDS`.

### B. Zona Segura / Puramente Aditiva (Visual, FX y UI)
Estos archivos solo suman efectos visuales, UI y localización (raro que choquen con cambios de gameplay/economía):
- **Core & Data:** `Defs.luau` (`UNLOCK_FAIR_ALL = 63`), `GameState.luau` (`bounties` + `nuke_fx`/`conquest_fx`), `SimStructures.luau`, `SimNukes.luau`, `SimArsenal.luau` (hooks `O(1)` de Bounty), `Cosmetics.luau` (`nuke_fx`, `conquest_fx`, emotes).
- **Map Layers:** `MapCamera.luau` (*trauma shake*), `FxLayer.luau` (Railgun/Artillery/Airstrike + Nuke/Conquest FX), `UnitLayer.luau` (Bombardero bimotor rediseñado + estelas), `StructureLayer.luau` (micro-vida con `zoom >= 5.0`), `NameLayer.luau` (badge `◎` de Bounty), `MapView.luau` (conecta `PingLayer` + `MapTimelapse`).
- **UI:** `UICtx.luau`, `UIRoot.luau`, `UIInteract.luau`, `UIRules.luau`, `ShopSlot.luau`, `Takeover.luau`, `Leaderboard.luau`, `Locker.luau`, `CrateButton.luau`, `CrateOpening.luau`, `Arsenal.luau`, `GameOver.luau`, `TitleScreen.luau`, `HelpOverlay.luau`, `Session.luau`.
- **Docs & Tests modificados:** `README.md`, `tests/cosmetics.luau`.

---

## 4. Pasos Exactos Antes de Apretar "Publish to Roblox" Hoy

1. **Correr los tests con Lune (si lo tenés instalado en tu notebook):**
   ```bash
   .bin/lune run tests/sim_bounty.luau
   .bin/lune run tests/daily_streak.luau
   ```
2. **Editar SOLO `src/shared/Data/GameConfig.luau`:**
   - `GameConfig.GAME_NAME` y `GameConfig.TITLE_WORDMARK` (si querés cambiar el título).
   - `GameConfig.UNIVERSE_ID = <TU_UNIVERSE_ID>` (desde Creator Dashboard).
   - `GameConfig.ADMIN_USER_IDS = { <TU_ROBLOX_USER_ID> }`.
   - Crear tus 4 **Developer Products cosméticos** en Creator Dashboard → Monetization → Developer Products (`crate` 49 R$, `crate_first` 15 R$, `crate3` 100 R$, `crate10` 299 R$, y opcionalmente `unlock_stars2x` 59 R$) y pegar los IDs en `GameConfig.PRODUCT_IDS`.
   - *(Opcional)* Si creás suscripción mensual, pegar `"EXP-..."` en `GameConfig.SUBSCRIPTION_ID`; si no, dejar `""` (se oculta limpiamente sin errores).
3. **Verificación rápida en Roblox Studio (Playtest Local Server + 2 Players):**
   - [ ] **Title Screen:** sin `Starter Pack` P2W, sin errores de `MarketplaceService` ni de `Subscription` en Output.
   - [ ] **Misiones y Racha (`★ Misiones`):** reclamar **Día 1** de la Racha (suma `+500 Stars`, cambia a `✓ Cobrado hoy`, y al tocar de nuevo no duplica).
   - [ ] **Locker:** ver barra `Fragmentos de Cofre: X / 100` y pestañas `Skins`, `Flags`, `Nuke FX`, `Conquista`.
   - [ ] **Partida Solo / Multi:** todas las armas del Arsenal gratis (`reload2x` oculto), Pings `[G]` / `1-4` y Emotes funcionando, Bombardero bimotor en Airstrike, Railgun con anillos Mach, micro-vida de estructuras al acercar zoom, mapa plano intacto.
   - [ ] **Bounty:** tras 3 min con >= 25% del mapa (o rompiendo una alianza), aparece `◎` en el mapa, chip `◎ BOUNTY` en Leaderboard y toast ES/EN.
   - [ ] **Game Over:** Timelapse reproducible (`Play/Pause`, `1x/2x`) + tarjetas MVP.
4. **Revisar audio/branding de terceros** en [`PUBLISH_CHECKLIST.md`](./PUBLISH_CHECKLIST.md) antes de abrir el juego al público masivo.
