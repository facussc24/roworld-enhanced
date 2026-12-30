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

## Para pensar (a Facu no lo termina de convencer cómo está)
4. **Al capturar una ciudad de nivel 3 se pierde el bonus.** Causa: hay un tope de una súper de cada tipo por jugador (`SimStructures:_pick_specials`).
   Si ya tenés una de ese tipo, la capturada queda como común. El tope existe para que el que va ganando no junte cientos.
   - Opciones: que la capturada conserve el bonus, o que se pueda elegir cuál es la súper. Medir antes con partidas simuladas.
5. **Que todos los edificios tengan algo en nivel 3**, también el radar (antimisiles), la defensa y el silo. Hoy solo ciudad, puerto y fábrica.
   - El radar sí mejora al subir: llega más lejos (`Rules.sam_range`, de 70 a 90 en nivel 3, 29 % más). Pero el juego no lo dice.
6. **Que la súper se compre con un botón** cuando el edificio está listo, en vez de volverse súper solo.

## De antes
- Canal de Panamá: cambia por dónde pasan los barcos, hay que probarlo aparte.
- Sin probar en el juego real: guardado entre partidas y compra del arcoíris.
