# Pendientes (anotado el 29/12/2026, después de que Facu jugó la versión publicada)

Nada de esto está hecho. Facu pidió anotarlo y dejarlo para después. La idea de fondo: **menos carteles y más foco en las ciudades súper.**

## Decidido por Facu
1. **Sacar el cartel de las 3 mejoras para elegir.** Molesta y corta la partida.
   - Está en `Core/SimUpgrades`, `Data/Upgrades`, `UI/UpgradePicker`. Se apaga con `upgrades = false` en la configuración de la partida.
   - Al sacarlo, corregir la ficha de Competitive ("All weapons, upgrades"), `Data/GameModes` y la ayuda.
2. **Los consejos ("TIP") molestan todo el tiempo.** Que casi no aparezcan. Están en `UI/Coach` (`Coach.TIPS`) y `UI/UIAdvisor`.
   - El consejo `floor` se repite a propósito (`again = true`); los demás salen una vez por jugador.
   - En su video se ve además "Troops low. Let them grow back" apilado varias veces mientras ataca: es el freno de las primeras 5 partidas
     (`Data/Tutorial.ROOKIE_MATCHES`, `ROOKIE_FLOOR`). Facu no lo nombró; revisar si conviene que salga una sola vez.
3. **Que se entienda para qué sirve cada súper.** Al pasar el mouse por el súper puerto no le dijo nada.
   - Causa probable, leída en el código y sin reproducir: `UIInteract` busca el edificio a 1 casilla del mouse (`structure_at(tile, 1)`), pero el dibujo ocupa
     muchas más con el mapa alejado. Y en un puerto el mouse cae seguido en el mar, donde no se muestra tarjeta.
   - Arreglo: buscar por el dibujo en pantalla, no por la casilla, y mostrar la tarjeta también sobre el mar.

4. **Sacar la marca amarilla que aparece al clickear para atacar** (un círculo donde tocás y puntitos que corren hacia ahí). "Siempre como bugeada, no me
   agrada nada". Es nuestra, no de RoWorld: `Map/AimLayer.luau`, y se engancha en `Map/MapView.luau` (`"aims"`) y `UI/UICtx.luau` (intent `attack`).
   - Queda puesta mientras dure el ataque y salta con cada clic. Los puntitos salen de la punta del avance, que cambia de lugar: por eso se ve a los saltos
     (leído en el código, sin medir).
   - Sacar solo el dibujo: el ataque sigue yendo hacia donde se toca, eso a Facu le gusta. Si hace falta alguna señal, un destello corto en el
     lugar del clic y nada más.

5. **Bomba a un aliado: dice "launched" y después da error** ("You can't nuke an ally"). Confuso: primero parece que deja.
   - Causa: dos reglas que se contradicen. La pantalla (`UI/UIRules.luau`, rama `is_nuke`) avisa "Breaks your alliance" y deja disparar; el motor
     (`Core/SimNukes.luau:145`) lo rechaza siempre. Y "launched" sale apenas se hace clic (`UI/UIInteract.luau:673` y `:789`), sin esperar respuesta.
   - Arreglo: en esa rama, si es aliado, devolver `reason = "That is your ally's land"`, como ya hace con los bombardeos aéreos. Así avisa antes del clic y no dispara.
6. **El modo Competitive tiene que ser online, contra personas.** Hoy la ficha arranca una partida sola contra bots, y Facu lo entendía como el modo online.
   - La ficha de Competitive debería llevar a una sala pública, y las salas públicas tienen que mostrar Competitive de forma clara.
   - Ojo: con pocos jugadores la sala se llena de bots. Decirlo en pantalla, no ocultarlo.
7. **Menos modos al principio.** Cinco fichas confunden, sobre todo Sinking Bombs. Simple hasta tener una base de jugadores.
   - Propuesta para charlar: dejar **Classic** (solo) y **Competitive** (online), y guardar Double Gold, Sinking Bombs y Crown para eventos o más adelante.
8. **El menú se parece demasiado a RoWorld**, sobre todo ARSENAL y SKINS. Darles forma propia. PARTY e INVITE están bien.
9. **La tarjeta de rango ("Lieutenant, 1000 stars to Captain") parece un botón y al tocarla no pasa nada.** Que abra algo (los rangos y qué falta) o que no parezca tocable.

## Para pensar (a Facu no lo termina de convencer cómo está)
10. **Al capturar una ciudad de nivel 3 se pierde el bonus.** Causa: hay un tope de una súper de cada tipo por jugador (`SimStructures:_pick_specials`).
   Si ya tenés una de ese tipo, la capturada queda como común. El tope existe para que el que va ganando no junte cientos.
   - Opciones: que la capturada conserve el bonus, o que se pueda elegir cuál es la súper. Medir antes con partidas simuladas.
11. **Que todos los edificios tengan algo en nivel 3**, también el radar (antimisiles), la defensa y el silo. Hoy solo ciudad, puerto y fábrica.
   - El radar sí mejora al subir: llega más lejos (`Rules.sam_range`, de 70 a 90 en nivel 3, 29 % más). Pero el juego no lo dice.
12. **Que la súper se compre con un botón** cuando el edificio está listo, en vez de volverse súper solo.

## De antes
- Canal de Panamá: cambia por dónde pasan los barcos, hay que probarlo aparte.
- Sin probar en el juego real: guardado entre partidas y compra del arcoíris.

## Cómo seguir mejorándolo: mirar el juego como un jugador
Facu pidió una guía para pensar mejoras todo el tiempo como un jugador real. Antes de dar por buena una versión, jugar una partida entera en la versión
**publicada** (no solo el archivo) y contestar esto. Sale de lo que él fue marcando al jugar:

1. En el primer minuto, ¿sé qué hacer sin leer nada? ¿Elegí yo, o el juego decidió por mí?
2. ¿Algo saltó en pantalla sin que lo pidiera? ¿Me tapó el mapa o me cortó una jugada?
3. Todo lo que parece un botón, ¿hace algo? Lo que hago, ¿me dice la verdad? (nunca "lanzado" si no se lanzó)
4. Paso el mouse por cada cosa: ¿me dice qué es y para qué sirve?
5. ¿Hay algo que sube de nivel o cuesta plata y no se nota para qué?
6. Lo que se mueve en el mapa, ¿se ve natural o a los saltos?
7. Cuando perdí o me sacaron algo, ¿entendí por qué? ¿Tuve tiempo de defenderme?
8. ¿Qué momento me divirtió más? Eso se agranda. ¿Qué me aburrió o me molestó? Eso se saca antes de agregar algo nuevo.

Regla: por cada cosa que se agrega, probar primero si se puede sacar otra. Un número (tropas, oro, distancia) no se cambia sin medirlo.

## Estado al 29/12/2026
- Público, mayores de 16. Fotos e imagen de la página de inicio puestas; tráiler en revisión.
- A Facu le gusta y le parece divertido, pero no lo va a volver a jugar hasta que esté más pulido. Queda publicado para ver si se suma gente.
- Orden sugerido: 5 (bomba al aliado), 1, 2 y 4 (sacar molestias), 3 (súper claras), 6 y 7 (modos), 9 y 8 (menú), y después 10 a 12.
