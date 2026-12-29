# Principios de Diseño — RoWorld Enhanced

Este documento fija las reglas de diseño, monetización justa e identidad visual de este repositorio.

---

## 1. Filosofía: 100% Juego Justo (Cero Pay-to-Win)
- **Igualdad total en partida:** Todas las herramientas, estructuras, armas y habilidades de gameplay (**Mega Nuke**, **Scattershot**, **Reinforcements**, **Artillery**, **Airfield / Airstrike**, **Railgun**) son accesibles para **todos los jugadores por igual** (`Arsenal.FAIR_PLAY = true` / `Defs.UNLOCK_FAIR_ALL`).
- **Sin ventajas competitivas pagas:** Prohibido vender beneficios directos en combate (por ejemplo, velocidad de recarga 2x `reload2x`, daño extra, mayor límite de tropas o armas exclusivas por Robux).

## 2. Monetización Cosmética + Cajas Gratuitas Difíciles (Estilo *League of Legends*)
- **Robux = 100% Cosméticos (0% ventaja en partida):**
  - Skins de territorio y banderas/íconos.
  - **Cosméticos de FX:** explosiones de nuke custom (*Plasma Azul*, *Supernova*, *Pulso del Vacío*), estelas de misiles y efectos de conquista (*Rayo Orbital + Corona*, *Triunfo Dorado*).
  - **Emotes tácticos coleccionables** para usar sobre tu nación durante la partida.
- **Cofres Gratuitos por Mérito (*Merit Crates* — `src/shared/Data/FairCrates.luau`):**
  - Se consiguen jugando **bien** (victorias reales, podios y conquistas con tiempo mínimo de partida; no por entrar y salir).
  - Son **intencionalmente difíciles y poco frecuentes** (requieren 100 puntos de Mérito por cofre y tienen un tope de **2 cofres gratis por semana**, inspirado en los cofres Hextech de *League of Legends*).
  - Al abrir un cofre gratuito se pueden obtener:
    - **55%** Stars bonus (`1.500`–`4.000` Stars).
    - **30%** Bandera / Ícono no poseído.
    - **15%** Cosmético / FX / Emote (ponderado por rareza: Common / Rare / Epic / Legendary).

## 3. Identidad Visual (Mapa Plano Original Intacto)
- **Respetar el mapa clásico de RoWorld:** El terreno plano y pixelado de `MapSurface.luau` se mantiene **100% intacto** (sin relieve realista pesado ni oscurecer el mapa base). La limpieza visual y lectura instantánea son la identidad del juego.
- **Mejoras puramente aditivas y optimizadas para celulares:**
  - Todo efecto animado vive en las capas móviles (`RofrontMapUnits` / `RofrontMapLabels`), usando object pooling y escritura por delta para no disparar relayouts de los ~13.000 objetos del mapa base.
  - Las micro-animaciones de estructuras solo se activan cuando el jugador acerca el zoom (`StructureLayer.MICRO_ZOOM`).

## 4. Módulos Implementados
1. **Fair Play & Cajas por Mérito (`FairCrates.luau`, `Arsenal.luau`, `Purchases.luau`, `Rewards.luau`):** Cero pay-to-win + progresión gratuita exigente estilo LoL.
2. **Pings Tácticos y Emotes (`Protocol.luau`, `Emotes.luau`, `MatchServer.luau`, `PingLayer.luau`, `PingWheel.luau`):** Comunicación rápida en 1 toque / tecla `G` para aliados (`¡ATACAR AQUÍ!`, `¡DEFENDER!`, `¡CUIDADO NUKE!`, `¡TREGUA!`) + emotes animados sobre tu nación, con rate-limit en servidor.
3. **Arsenal FX Exclusivos (`UnitLayer.luau`, `FxLayer.luau`, `MapCamera.luau`):**
   - **Artillery:** fogonazo de disparo + arco con estela de humo + impacto ígneo.
   - **Railgun:** anillo de carga cian + haz electromagnético instantáneo con anillos Mach + onda de choque + *trauma recoil* suave.
   - **Airstrike (rediseñado):** silueta de **avión bombardero claramente reconocible** (fuselaje, alas en flecha, cola y estelas en las puntas de las alas + sombra en tierra) — descartada la flecha triangular oscura — soltando una línea secuencial de bombas.
4. **Cosméticos de FX (`Cosmetics.luau`, `FxLayer.luau`, `UnitLayer.luau`, `GameState.luau`, `Purchases.luau`):** Nukes *Plasma Azul*, *Supernova*, *Pulso del Vacío* y conquistas *Rayo Orbital + Corona* y *Triunfo Dorado* sincronizados para toda la partida.
5. **Micro-vida en Estructuras (`StructureLayer.luau`):** *Pop-in* elástico al 100% de construcción, barrido verde de radar en SAMs, humo pixel en Fábricas, brillo dorado al subir de nivel en Defense Posts y LED rojo pulsante en Silos listos (solo en zoom cercano).

## 5. Licencia y Publicación en Roblox
- Basado en **RoWorld** (`lukechatton/roworld`) y **OpenFront.io** bajo licencia **GNU AGPL v3.0** (`LICENSE`).
- `LobbyHttp.ENABLED` viene en `false` por defecto para publicar directamente en Roblox usando `MemoryStoreService` gratuito sin depender de ningún servidor externo.
