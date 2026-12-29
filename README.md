# RoWorld Enhanced

Versión mejorada de **RoWorld** (port de *OpenFront.io* para Roblox, licencia **GNU AGPL v3.0**) enfocada en **juego 100% justo (cero pay-to-win)**, **comunicación de equipo** y **pulido visual aditivo** manteniendo intacto el estilo plano y limpio del mapa original.

Ver [DESIGN_PRINCIPLES.md](./DESIGN_PRINCIPLES.md) para la filosofía completa del proyecto.

## Mejoras incluidas
- **100% Fair Play (Cero Pay-to-Win):** Todas las armas/estructuras del Arsenal (`Mega Nuke`, `Scattershot`, `Reinforcements`, `Artillery`, `Airfield`, `Railgun`) disponibles para todos por igual; `reload2x` desactivado como ventaja paga.
- **Cofres Gratuitos por Mérito (estilo *League of Legends*):** Progresión exigente y justa por victorias/desempeño real (hasta 2 cofres gratis por semana) con Stars, banderas/íconos y cosméticos.
- **Pings Tácticos y Emotes en el Mapa:** Pings animados para aliados (`¡ATACAR AQUÍ!`, `¡DEFENDER!`, `¡CUIDADO NUKE!`, `¡TREGUA!`) + emotes coleccionables sobre naciones, accesibles con 1 toque o tecla `G`.
- **Arsenal FX Exclusivos:** Efectos propios para Artillery, Railgun (haz electromagnético + anillos Mach + trauma shake suave) y Airstrike (bombardero reconocible con alas, cola, estelas y pasada de bombas).
- **Cosméticos de FX (100% estéticos):** Explosiones de Nuke (*Plasma Azul*, *Supernova*, *Pulso del Vacío*) y efectos de conquista (*Rayo Orbital + Corona*, *Triunfo Dorado*).
- **Micro-vida en Estructuras (zoom cercano):** *Pop-in* al terminar de construir, radar en SAMs, humo pixel en Fábricas, destello al subir de nivel en Defense Posts y LED pulsante en Silos listos.
- **Listo para publicar 100% nativo en Roblox:** `LobbyHttp.ENABLED = false` por defecto (usa `MemoryStoreService` gratuito de Roblox sin servidores externos).

## Desarrollo con Rojo
```bash
rojo serve default.project.json
```

## Créditos y Licencia
- Código base: **RoWorld** (`lukechatton/roworld`) y **OpenFront.io** y contribuidores.
- Licencia: **GNU Affero General Public License v3.0 (AGPL-3.0)** — ver [LICENSE](./LICENSE).
