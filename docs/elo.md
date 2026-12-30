# Elo de Conquistia

La cola de Competitive sigue abierta a todos los niveles. Con poca población, separar la espera por rango haría más difícil encontrarse. La diferencia de Elo modifica el valor de una victoria. Solo y Multiplayer siguen usando las estrellas de carrera.

## Cuándo cambia

1. El servidor fija la lista al empezar el juego, después de elegir posiciones. Se necesita otra persona que haya entrado con su propia cuenta, fuera de tu grupo, con un perfil de Elo disponible. Los bots y espectadores nunca entran en el cálculo. Quienes se sumen una vez empezada la partida no puntúan. Si no hay rival válido, la partida sirve de práctica.
2. Ambos deben seguir en juego al menos un minuto y dar dos órdenes exitosas separadas por diez segundos o más. Cuentan ataques, construcciones, transportes y lanzamientos aceptados por el simulador. El contador usa tiempo de simulación.
3. Tiene que haber combate directo entre los dos. Cuenta capturar una casilla del otro con tropas o un desembarco, que una explosión le quite territorio, dañar sus tropas o edificios con armas del Arsenal (Artillery, Airfield, Railgun), o impactar sus transportes o barcos de guerra. Los combates de cada uno contra bots no habilitan el duelo. En la tabla, HUMANS permite localizar a las otras personas incluso entre 49 bots.
4. Gana el que sobrevive más tiempo entre esos dos jugadores. Si ambos llegan al final, solo se puntúa ese duelo si uno ganó la partida. Si salen en el mismo paso o ambos sobreviven a la victoria de un tercero, no hay transferencia. Después de un combate válido, la eliminación es una derrota aunque otra nación haya dado el último golpe.
5. Salir voluntariamente cuenta como derrota en los duelos válidos. Una desconexión tiene 30 segundos de simulación para volver a la misma nación si sigue viva y la partida continúa. Pasado el plazo se usa la hora de desconexión. Los resultados se calculan cuando queda como máximo una persona en competencia o termina el juego. No se puntúa por seguir conquistando bots después.

## Puntos y rangos

Se empieza con 1.000 Elo y sin clasificación hasta el primer resultado válido. Los niveles son Bronze por debajo de 1.000, Silver desde 1.000, Gold desde 1.150, Platinum desde 1.300, Diamond desde 1.450 y Master desde 1.600. La tarjeta de rango muestra por separado el Elo, los partidos puntuados, el último cambio y la carrera por estrellas.

La expectativa del vencedor es 1 / (1 + 10^((Elo del rival − Elo propio) / 400)). Para cada duelo se toma la mayor cantidad de rivales válidos de los dos participantes. El valor de K es 16 para un rival, 24 para dos y 32 para tres o más. La ganancia del vencedor es K × (1 − expectativa) dividido por esa cantidad de rivales. El perdedor recibe el valor opuesto. Las variaciones se suman antes de redondear a enteros. El mínimo es cero Elo.

Contra la misma cuenta, en una ventana móvil de 24 horas, se aplica el 100 %, 50 %, 25 % y luego 0 % por duelo. Por ejemplo, una primera victoria entre dos personas de 1.000 Elo deja a una en 1.008 y a la otra en 992. Un rival distinto tiene su propio límite. Las ponderaciones reducen el incentivo de arreglar resultados, aunque dos cuentas controladas por la misma persona pueden parecer rivales independientes.

## Guardado y comprobación

El servidor usa ConquistiaElo1 y en Studio usa ConquistiaElo1_studio. El perfil se carga de forma independiente del inventario. Si la lectura falla, la cuenta no puntúa. Cada actualización parte del dato guardado y conserva los últimos 128 identificadores de partida para evitar duplicados. Los rivales recientes no se envían al cliente. Las escrituras se reintentan individualmente. Un corte prolongado puede impedir confirmar el guardado de una cuenta aunque el de la otra haya funcionado.

Las pruebas locales están en tests/competitive_elo.luau y tests/competitive_match.luau. En Roblox usar dos cuentas independientes en servidores de la misma versión, comparar el Elo al entrar, verificar que no cambie sin combate y repetir con territorio disputado. Probar la reconexión durante el plazo si se puede volver al mismo servidor. Verificar el guardado en otro servidor y comprobar que la práctica y las estrellas no alteren el Elo.
