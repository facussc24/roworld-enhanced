# Conquistia · revisión del 30/12/2026

La versión candidata está armada para probar. La lista de abajo describe el código de esta rama. Falta validar el comportamiento en Roblox antes de actualizar la experiencia.

## Cambios implementados

1. Las partidas normales ya no ofrecen elegir entre tres mejoras. Se actualizaron la ayuda y las fichas.
2. Como máximo aparece un consejo contextual por partida. El aviso de tropas bajas aparece una sola vez y se conserva la protección inicial.
3. La inspección sigue el dibujo visible del edificio, incluso sobre el agua. Explica las súper, el alcance del antimisiles y la capacidad del silo.
4. Se quitó la marca amarilla y sus puntos. El ataque conserva el destino elegido.
5. La interfaz comprueba las alianzas antes de enviar la orden y evita anunciar un lanzamiento que el servidor puede rechazar.
6. Competitive abre una sala pública de World. Su cola está separada de las dos colas casuales. Se avisa que los bots completan los lugares vacíos.
7. Hay tres opciones principales. Solo permite configurar mapa y dificultad. Multiplayer agrupa todos contra todos y equipos. Competitive agrega armas avanzadas y edificios súper. Double Gold, Sinking Bombs y Crown quedan fuera del menú.
8. Arsenal y Skins tienen accesos nuevos. Skins muestra el saldo. Se conservaron Party e Invite.
9. La tarjeta distingue la carrera por estrellas del [Elo competitivo](./docs/elo.md). Se puede filtrar por humanos en la tabla de Competitive. Falta probar con dos cuentas en Roblox.

## Decisiones de diseño abiertas

10. Sigue activa una súper por tipo y jugador. Una captura repetida retiene el nivel y puede reemplazar a la activa si se pierde. La ficha lo explica. Falta decidir si conviene permitir varias o elegir cuál activar.
11. Medir el impacto antes de agregar variantes súper de antimisiles, defensa y silo.
12. Evaluar si se prefiere un botón de compra en lugar de la activación automática.

## Para probar

- Recorrer [la lista de publicación](./PUBLISH_CHECKLIST.md) en un teléfono y con dos cuentas. Priorizar salas, mapa, guardado y tienda.
- Tratar el canal de Panamá aparte porque cambia las rutas de barcos.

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
