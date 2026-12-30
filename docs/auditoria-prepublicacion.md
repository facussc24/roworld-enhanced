# Auditoría pre-publicación y notas para continuidad (30/12/2026)

Notas generadas sobre la rama `codex/conquistia-prepublicacion` (commit `4662543`) tras auditoría técnica en 3 fases (revisión de Elo/matchmaking, simulación/gameplay, UX/UI cliente, infraestructura/release y verificación cruzada), respetando `DESIGN_PRINCIPLES.md` y las 8 preguntas de jugador de `PENDIENTES.md`.

---

## 1. Qué ya quedó corregido en esta rama (`fix/conquistia-prepublicacion-audit`)

1. **Liquidación de Elo en desconexión y cierre (`src/server/MatchServer.luau`, `src/server/ServerMain.luau`):**
   - `MatchServer._step_elo(sim, force_over)` ahora se fuerza con `true` justo antes de `_close_match()` (cuando `#self._order == 0`), `_abort_match()` y `shutdown()`, evitando que cerrar Roblox (`Esc → Leave` / cerrar app) y que el ganador salga antes de 30s borre el `Sim` con **0 Elo liquidado**.
   - En Reserved Servers (`elo.no_reconnect = is_match_server`), donde hoy no existe reconexión a una partida en curso, la desconexión se liquida de inmediato sin trabar 30s.
   - `MatchServer._competitive_roster()` toma los rivales vivos directamente de `sim._ranked.rows` (solo jugadores elegibles para Elo; evita mostrar gente que no puntúa o borrar rivales durante la ventana de gracia).
2. **Guardado de Elo, `Handoff`, `BindToClose` y arranque en frío (`src/server/ServerMain.luau`, `src/server/Handoff.luau`):**
   - `OP.LEAVE` en servidor de partida espera hasta 5s el `EloStore.save` pendiente del jugador antes de `teleports.to_hub`, evitando que el Hub lea Elo viejo al volver.
   - `Handoff` soporta la 4.ª parte opcional `"e"` (resumen de Elo) para evitar lecturas frías a DataStore en cada teleport (manteniendo 3 partes por defecto para compatibilidad con `tests/handoff.luau`).
   - `elo:load` reintenta en segundo plano ante throttling transitorio de DataStore en vez de quedar trabado en `"Elo offline"` toda la sesión; `elo:settle` usa `SharedClock.now()`.
   - `BindToClose` ejecuta `SettingsStore.flush(true)` y la espera de `paying` en paralelo dentro de 22s antes de teletransportar jugadores.
   - `Players.PlayerAdded` y el bucle inicial `Players:GetPlayers()` quedaron unificados en `on_player_added` para no saltear `host:set_present`, `host:set_roster` ni `join_party_on_arrival` en arranques en frío; `party_by_uid` se limpia en `PlayerRemoving`.
3. **Combate propio de Competitive en Elo (`src/shared/Core/SimArsenal.luau`, `src/shared/Core/SimWarships.luau`, `src/shared/Core/Sim.luau`, `docs/elo.md`):**
   - `SimArsenal:_strike` (Artillery, Airfield, Railgun) y `SimWarships:_hit` (transporte / barco de guerra) ahora llaman `_ranked:contact(...)`.
   - `Sim._apply_intent` llama `_ranked:action(...)` al ejecutar `reinforce` o `move_warship` con éxito.
   - `docs/elo.md` punto 3 actualizado para reflejarlo.
4. **Verdad del Elo en UI (`src/client/Session.luau`, `GameOver.luau`, `TitleScreen.luau`, `TopStatus.luau`, `PauseMenu.luau`, `ModeCards.luau`, `UIRoot.luau`, `Protocol.luau`):**
   - `OP.ELO` admite un 2.º argumento opcional de estado de partida (`ranked` / `practice` / `rated` / `capped` / `no_pvp` / `save_failed`) y `Session` emite `elo_changed` y `cosmetics_changed`.
   - `GameOver` muestra una píldora dedicada con el resultado real de Elo en Competitive.
   - `MatchServer.lobby_info` expone `ranked_ready` autoritativo para que la sala de espera no muestre como Ranked una sala con solo una party o con Elo caído.
   - `TopStatus` agrega un indicador compacto `RANKED` / `PRACTICE` (sin nuevos paneles); `PauseMenu._ask_leave` advierte que salir de una Competitive puntuada cuenta como derrota de Elo; `ModeCards` mantiene visible `"World · Super buildings"` junto al Elo en PC; `UIInteract.hover_spec` marca `"Player: Human"` al pasar el mouse por rivales de Competitive (manteniendo el mapa limpio).
5. **Filtro `HUMANS` del `Leaderboard` (`src/client/UI/Leaderboard.luau`):**
   - Movido a una subfila propia debajo del header para que entre dentro de `<= 250px` en móvil y `300px` en PC.
   - La línea de optimización de tablero cerrado usa `if not self.expanded then` y la píldora colapsada muestra siempre el puesto real del mapa (`ctx:rank_of(me)`), no el `#1` filtrado.
   - `close_for_match()` resetea `humans_only` y el estado del botón; tocar el filtro en móvil refresca `_opened_msec`.
6. **Coherencia de botones/textos y menú radial (`GameOver.luau`, `Arsenal.luau`, `UIInteract.luau`):**
   - `+Stars` en `GameOver` abre `SKINS` (`open_locker`) en lugar de `Arsenal` (coincidiendo con su tooltip).
   - `Arsenal` oculta el saldo de estrellas bajo `FAIR_PLAY` y aclara `"Available in your build bar in Competitive matches."` en vez de `"in every match"`.
   - `UIInteract.on_radial` revalida `availability`/`placement`/`act.ok` en `build:`, `attack`, `boat` y `availability` en `nuke:` antes de mostrar confirmaciones flotantes.
7. **Tests agregados:** regresiones en `tests/competitive_match.luau`, `tests/handoff.luau` y `tests/uiscreens_logic.luau`.
   - *Nota de verificación:* `node armador/armar.js publicar` compiló limpio (6.8 MB), pero `lune` no estaba instalado en la PC Windows donde se hizo esta rama — **correr `lune run ...` en el entorno de pruebas antes de mergear/publicar.**

---

## 2. Decisiones abiertas para definir con Facu

1. **Rivales humanos en el mapa (`NameLayer.luau`):** En esta rama se mantuvo el mapa limpio (`DESIGN_PRINCIPLES.md` #5) y los humanos se distinguen en `Leaderboard` + al pasar el mouse. Queda a criterio de Facu si activar o no el badge `HUMAN` sobre el mapa para Competitive.
2. **Grupos (Party) y alianzas en Competitive FFA:** Se conservó el comportamiento de `docs/elo.md` #1 y `PENDIENTES.md` #8 (las parties pueden entrar sin puntuar entre sí). Falta decidir si, cuando suba la población, Competitive pasa a ser cola individual pura sin alianzas humanas (y mover `TeleportData.party` a `Handoff` para evitar manipulación cliente).

---

## 3. Hallazgos anotados para analizar después (dejados afuera a propósito)

### A. Bugs lógicos reales (buenos candidatos para el próximo commit chico)
- **`SimRegions.luau:184-205`:** Quien baja a 31% bloquea indefinidamente a quien controla 69% (`LOSE_SHARE = 0.30`); además, en empates >40%, el `for id = 1, sim.owner_total` favorece siempre a naciones IA (IDs `1..71`) sobre humanos (`328+`).
- **`Sim.luau:403-405, 502-510, 1810-1834` y `SimState.luau:580-585`:** `add_bot_player` mete los 47–49 bots en `self.humans`, por lo que `OVER_DEFEATED` / `OVER_ABANDONED` nunca disparan mientras viva un bot y `SimState.msg` genera mensajes privados para bots. Además `remove_human` deja la nación abandonada como "zombi pasivo" sin IA pero con protección de humano.
- **Artillería silenciosa y Spawn Shield (`SimArsenal.luau:161-199, 277-315`, `SimNukes.luau:122-254`):** `N_SHELL` omite `add_grudge`, `o_attacked_tick` y alertas al humano víctima; `launch_nuke` y `_battery_target` no revisan `shielded(tg)` ni bajan el escudo del atacante.
- **Guardas de modo y Studio (`MatchServer.luau:464-485, 872-899`, `ServerMain.luau:542-566, 698-715`):** Sin `deps.lobby`, `config.game_mode` queda `nil` y `Sim` prende `plain = false`; `can_take_over` no bloquea `takeover` en servidor bajo `FAIR_PLAY` o `competitive`; en Studio sin DataStore `eloDB` no tiene fallback en memoria; `studio_lobby` global se sobrescribe entre clientes.
- **Modo Team (`SimState.luau:837-847` vs `GameState.luau:358-363`, `SimNukes.luau:154-166`):** Un compañero que abandona no se puede atacar desde el cliente porque `GameState:are_allies` no recibe `o_left`; Scattershot valida edificios aliados a 30 casillas pero las submuniciones alcanzan 64 (latente mientras Team sea `plain = true`).

### B. Hardening de servidor y escala
- **`OP.JOIN` en Hubs públicos (`ServerMain.luau:1186-1200`):** Un Hub público despacha `OP.JOIN` a `MatchServer` sin verificar `is_match_server` (ni siquiera cuando un clic en `"RETRY"` cae antes de inicializar `SharedClock`), pudiendo levantar un `Sim` 2000×1000 en un Hub de 50 jugadores.
- **`OP.ANALYTICS` y `OP.SETTING` (`ServerMain.luau:873-883, 951-960`):** Agregar allowlist para que clientes no puedan falsificar telemetría de servidor, disparar el bonus único de 1.000 estrellas del tutorial sin jugarlo ni pisar la sección `"stats"`.
- **Escala DataStore y partidas de 3+ humanos (`DsGate.luau:61-67`, `CompetitiveElo.luau:77`, `EloStore.luau:57-58`):** Compartir contador `in_flight` global en `DsGate`; con 3+ humanos, la liquidación diferida hasta el final puede pisar `last` de partidas más nuevas si no se guarda `lastTime`.

### C. Balance y diseño (medir antes de tocar · `DESIGN_PRINCIPLES.md` #3 y #4)
- **Balance de Competitive (`MatchServer.luau:80`, `Rules.luau:960, 987-1001, 1102-1108`, `SimCoalition.luau:10-50`):** Evaluar con simulaciones medidas: bots Easy/Novice (`MP_DIFFICULTY = 0`), `Reinforcements` (+20% cap por 100K fijos), `Railgun` (disparo gratis global inbloqueable), `Coalition` activa en FFA competitivo, y ventana de rendición 0:30–0:59 antes de `MIN_TICKS = 600`.

### D. Pulido UX/UI y deuda de publicación
- **UI móvil y textos (`TitleScreen.luau`, `RankCard.luau`, `UIInteract.luau`, `HelpOverlay.luau`, `Arsenal.luau`):** Ocultar opciones de Solo al ver colas online; agregar cierre por clic afuera / `Escape` a `RankCard` y revisar superposición en teléfonos landscape chicos; avisar al mejorar una 2.ª Súper a Nivel 3 que quedará como respaldo; agregar descripción de Ciudad/Puerto/Fábrica en Classic; actualizar textos viejos (`"globe"`, `"Classic"`, `"+5,000 free Stars"`).
- **Assets upstream y `armador` (`PUBLISH_CHECKLIST.md:27-30, 39`, `UiShapes`, `MapSprites`, `UiIcons`, `ArsenalArt`, `armador/armar.js`, `armador/verificar.luau`, `NOTICE.md`):** ~98 texturas core (incluyendo `title_glow`) aún apuntan a la cuenta de RoWorld; `armador/armar.js` falla silenciosamente si se omite el nombre de salida; sumar validaciones de release en `verificar.luau`; actualizar `NOTICE.md:11` y pushear exactamente la versión publicada por AGPL v3.
