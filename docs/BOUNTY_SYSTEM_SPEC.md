# Especificación de Diseño y Arquitectura — Sistema de Recompensas (*Bounty*) y Anti-Snowball Natural

> **Principio rector (`DESIGN_PRINCIPLES.md`):** 100% Juego Justo (cero Pay-to-Win), respeto total al mapa plano clásico de RoWorld y cero nerfs artificiales que castiguen injustamente al jugador habilidoso.

---

## 1. Diagnóstico: ¿Qué problema real resuelve?

En partidas masivas de conquista territorial (hasta 50–88 jugadores), aparece casi siempre el mismo patrón crítico alrededor del minuto 6–10:
1. Un jugador logra una ventaja temprana y alcanza el **30%–40% del mapa** (*snowball*).
2. Los demás jugadores, dispersos y sin incentivos concretos para coordinarse, sienten que la partida "ya está definida" y **abandonan la sala** o dejan de defenderse.
3. El final de la partida se vuelve lento y predecible (menos tensión, menor duración promedio de sesión y menos momentos memorables).

**Error clásico que debemos evitar:** nerfear artificialmente al #1 (por ejemplo, restarle tropas o frenarle la economía por ir ganando). Eso frustra al mejor jugador y destruye el mérito competitivo.

**Solución propuesta:** un **Sistema de *Bounty* (Recompensa por Cabeza) orgánico** que:
* Motiva a los rivales a **unirse tácticamente contra el líder** (sin romper las reglas base del combate).
* Recompensa a los atacantes de forma **proporcional al daño real** (evitando robos injustos de último golpe).
* **También premia al líder perseguido** si logra sobrevivir a la cacería como *Final Boss* del mapa.

---

## 2. Reglas de Juego y Mecánicas

### 2.1 Dos fuentes de *Bounty*

#### A. Bounty de Hegemonía (Dominio Territorial)
Se activa automáticamente sobre el **#1** cuando se cumplen **todas** estas condiciones:
* La partida lleva al menos **180 segundos (3 min)** en `PHASE_PLAYING`.
* En modos por equipos (*Team Games*), aplica al **jugador líder del equipo dominante** si su equipo supera el umbral.
* El porcentaje de tierra habitable controlada cruza uno de 3 niveles:

| Nivel | Título | Umbral de Mapa | Pool de Oro en Partida | Bono Post-Partida (Stars / Mérito) |
| :--- | :--- | :---: | :---: | :---: |
| **Nivel 1** | **Amenaza** (*Threat*) | `>= 25%` | `250K` oro (escala con mapa) | `+400` Stars · `+8` Mérito |
| **Nivel 2** | **Tirano** (*Tyrant*) | `>= 38%` | `600K` oro | `+900` Stars · `+15` Mérito |
| **Nivel 3** | **Emperador Objetivo** (*Target Emperor*) | `>= 50%` | `1.2M` oro | `+1.500` Stars · `+25` Mérito |

*(El nivel sube automáticamente si el líder sigue creciendo, pero tiene una histéresis de `-3%` para no prenderse y apagarse cada segundo en la frontera).*

#### B. Bounty de Traidor (Diplomacia con Consecuencias)
RoWorld ya marca a quien rompe una alianza hostilmente (`traitor_until` / evento `Ev.TRAITOR`).
* Al activar la marca de traidor, se le asigna un **Mini-Bounty temporal de 90 segundos** (pool acotado: `150K` oro + `+250` Stars / `+5` Mérito si cae).
* Traicionar sigue siendo una jugada táctica válida, pero ahora genera una reacción inmediata y divertida en el vecindario.

---

### 2.2 Reparto Justo de la Recompensa (Sin *Kill-Steal*)

Un problema clásico de los bounties es que alguien haga el 95% del trabajo y un tercero dé el último golpe y se lleve todo. Lo resolvemos dividiendo el bounty en **2 pagos**:

1. **Pago por Desgaste en Vivo (40% del pool de oro):**
   * Por cada bloque real de territorio (`~1%` del mapa) que le arrebatás al objetivo, recibís una fracción inmediata de oro en partida.
   * **Efecto táctico:** ese oro inmediato te permite construir puertos, defensas o artillería para sostener la contraofensiva.
2. **Gran Pago de Derrocamiento / Eliminación (60% del pool de oro + 100% de Stars/Mérito):**
   * Se dispara cuando el objetivo **pierde el puesto #1** (y baja por debajo de `umbral - 5%`) o es **eliminado**.
   * El servidor calcula la **ventana de contribución de los últimos 90 segundos** (tiles arrebatados + estructuras destruidas + tropas abatidas del objetivo) y reparte el premio proporcionalmente entre los **hasta 3 contribuidores principales** (mínimo `15%` de participación para cobrar).

---

### 2.3 Recompensa para el Perseguido: *"Sobrevivir a la Cacería"*

Para que ser el #1 con Bounty se sienta **épico** y no un castigo:
* Si sos objetivo de Bounty de Hegemonía y lográs **sostenerlo durante 120 segundos continuos** sin perder el #1 (o **ganás la partida** con el Bounty activo), cobrás el bono **"Rey Intocable"**:
  * `+20%` del pool en oro en partida (al cumplir los 120 s).
  * `+600` Stars y `+15` Mérito (al final de la partida, sujeto al tope semanal de `FairCrates`).
  * Progreso directo para un **Logro Exclusivo** no comprable (*"Final Boss"*).

---

## 3. Reglas Anti-Abuso y Balance (Zero Exploits)

1. **Sin fuego amigo ni *win-trading* de Party/Equipo:**
   * Compañeros de equipo (`o_team`), aliados actuales y miembros de la misma **Party** **nunca** suman contribución ni cobran bounty del objetivo.
2. **Marca de Agua Máxima (*High-Water Mark*) contra farmeo de frontera:**
   * El pago por desgaste solo cuenta cuando el objetivo cae por debajo de un **nuevo mínimo territorial** dentro de la ventana de 60 s (intercambiar 20 tiles ida y vuelta en una frontera NO genera oro infinito).
3. **Topes de Economía:**
   * El oro máximo entregado por bounty en toda una partida está acotado para evitar hiperinflación en *late game*.
4. **Solo en partidas competitivas / con mínimo de jugadores:**
   * Stars y Mérito del bounty requieren al menos `4 minutos` de partida real (consistente con `FairCrates.MIN_PLAY_MIN`) y en Solo pagan al `50%` igual que el resto de recompensas.

---

## 4. Presentación Visual (Mapa Plano 100% Intacto)

Cero efectos invasivos sobre el terreno:
* **Mapa (`NameLayer.luau`):** pequeño badge dorado de diana (`◎`) pegado a la corona del #1 (o rojo de traidor) + texto discreto del bounty al hacer hover sobre su nación.
* **Leaderboard (`Leaderboard.luau`):** chip compacto dorado `BOUNTY` junto al nombre del objetivo (tocarlo enfoca la cámara en él).
* **Aviso en vivo (`AlertBanner` / `EventFeed`):** notificación limpia y breve al activarse un nivel de bounty o al ser derrocado (*"¡RECOMPENSA Nv.2 sobre ALEMANIA! +600K Oro"*), integrada naturalmente con los **Pings Tácticos (`¡ATACAR AQUÍ!`)**.
* **Bilingüe automático:** todos los textos viven en `src/shared/Data/Locale.luau` (ES / EN).

---

## 5. Arquitectura Técnica Sugerida (Para Implementar en RoWorld)

Diseño 100% determinista dentro de la simulación por ticks para mantener cero desyncs entre servidor y clientes:

1. **`src/shared/Core/SimBounty.luau`** (mixin nuevo del `Sim`, instalado igual que `SimArsenal`):
   * Estado determinista:
     * `self.bounty`: `{ [owner_id] = { kind = "leader" | "traitor", level = 1..3, started_tick, pool_gold, paid_gold, low_tiles, contribs = { [attacker_id] = score } } }`
   * Hooks dentro del `Sim`:
     * Al cambiar dueño de un tile de un objetivo con bounty → registra contribución del atacante y evalúa pago por desgaste (*high-water mark*).
     * Al destruir estructura o eliminar objetivo → dispara liquidación proporcional a Top 3 contribuidores y emite evento `Ev.BOUNTY`.
     * Cada 10 ticks (1 s) → evalúa activación/subida de nivel por `%` de tierra habitable y cumple el hito de supervivencia de 120 s (*Rey Intocable*).
2. **`src/shared/Core/Ev.luau` & `GameState.luau`**:
   * Nuevo evento compacto `Ev.BOUNTY` (`{ Ev.BOUNTY, action, target, level, pool_gold, winners? }`) reflejado en `state.bounties` + señal `state.bounty_changed`.
3. **`src/shared/Data/Stars.luau` & `FairCrates.luau` & `DailyQuests.luau`**:
   * `Stars.Tracker` acumula `bounty_stars` y `bounty_merit` de la partida (servidor-autoritativo en multiplayer) y opcionalmente alimenta misiones diarias (*"Participá en derrocar 1 objetivo con Bounty"*).
4. **Cliente (`NameLayer.luau`, `Leaderboard.luau`, `EventFeed.luau`, `Locale.luau`)**:
   * Renderizado liviano y bilingüe de la insignia de bounty, chip en el leaderboard y anuncio de derrocamiento / supervivencia.

---

## 6. Plan de Pruebas antes de Publicar
* **Test determinista (`tests/sim_bounty.luau`):** verificar que los niveles 25%/38%/50% activen exactamente en el tick esperado, que el *high-water mark* bloquee el farmeo de frontera ida y vuelta, y que el reparto Top 3 sume exactamente el 100% del pool sin redondeos negativos.
* **Test anti-abuso:** comprobar que aliados/teammates reciban `0` contribución y `0` oro.
* **Playtest en Roblox Studio:** verificar claridad visual del badge junto a la corona y legibilidad en pantalla de celular.
