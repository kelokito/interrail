# Cómo se dibujan los mapas

Cada `.txt` de esta carpeta es una ciudad vista desde arriba: **30 columnas × 18 filas**.
Arriba es el norte (el fondo de la pantalla). Edita el texto y vuelve a ejecutar el juego.

| Símbolo | Significado | Símbolo | Significado |
|---|---|---|---|
| `.` | césped | `T` | árbol (bloquea) |
| `,` | adoquín | `l` | farola (bloquea) |
| `s` | arena | `b` | banco (bloquea) |
| `f` | flores | `v` | barca amarrada en el agua (bloquea) |
| `~` | agua (bloquea) | `=` | puente o muelle |
| `A` `B` `C` `D` | casas: cada rectángulo de la misma letra es una casa | `M` | monumento (un único rectángulo) |
| `E` | estación (un único rectángulo) | `1` `2` | salida de cada jugador |
| `N` | personaje local | `J` | quien organiza el minijuego |
| `O` | caballete con vuestras fotos | `*` | postal escondida (3 por ciudad) |

`tests/run_tests.sh` comprueba el tamaño de los mapas y que se pueda llegar a todo.
Para las estaciones, los jugadores interactúan desde la fila de debajo del edificio.
