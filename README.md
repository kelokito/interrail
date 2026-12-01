# Interrail

Juego cooperativo para dos que recrea nuestro interrail. Se recorren las ciudades del viaje,
se juega a un minijuego en cada una y se llena un álbum con las fotos de verdad.

**Ruta:** Barcelona → Ámsterdam → Bruselas → Luxemburgo → Estrasburgo → Basilea → Salzburgo →
Bled → Zagreb → Hvar → Split → Barcelona

Está hecho con Godot 4 en estilo **2.5D**: mundo 3D sencillo, cámara inclinada y personajes
pixelados, como en los RPG de consola portátil de finales de los 2000. Todo el arte es propio y
se genera con código; no se usan gráficos, personajes ni música de otros juegos.

> **Estado:** prototipo jugable de principio a fin. Lo que falta está en [planning.md](planning.md).

## Cómo ejecutarlo

Necesitas esta carpeta y **Godot 4.7 o posterior**, en versión estándar (no .NET). El prototipo está
probado en Linux con la 4.7.2; en Windows y macOS todavía no.

### Desde el editor (Linux, Windows y macOS)

1. Descarga [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/), descomprímelo y
   ábrelo. No hace falta instalarlo.
2. Pulsa **Importar** y selecciona el `project.godot` de esta carpeta.
3. Cuando termine la importación, pulsa **F5** (en macOS, **⌘B**).

Las siguientes veces, el proyecto ya aparecerá en la lista de Godot.

### Desde la terminal (Linux)

**1. Instala Godot (una vez).** No hace falta `sudo`:

```bash
cd "$(mktemp -d)"
wget https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
unzip Godot_v4.7.2-stable_linux.x86_64.zip
mkdir -p ~/.local/bin
mv Godot_v4.7.2-stable_linux.x86_64 ~/.local/bin/godot
```

Si después no se encuentra `godot`, cierra la sesión y vuelve a entrar para que `~/.local/bin` se añada
al `PATH`.

**2. Importa el proyecto (una vez en cada portátil).** Desde la carpeta del proyecto:

```bash
godot --headless --path . --import
```

> No te saltes este paso en una copia nueva: sin él, el juego falla con errores como
> `Identifier "UI" not declared`. Godot guarda el resultado en `.godot/`, que no se sube a git. Si
> vuelven a aparecer tras actualizar el proyecto, repítelo.

**3. Juega:**

```bash
godot --path .
```

Para abrir el proyecto en el editor, usa `godot -e --path .`

### Sin instalar Godot

También se puede [exportar el juego](#exportar) y copiar el ejecutable al otro portátil.

## Cómo jugar

En el menú, elige **Jugar en este portátil**, escribid vuestros nombres y pulsa **Empezar un viaje
nuevo**. Para usar dos portátiles, consulta [la sección siguiente](#jugar-con-dos-portátiles).

| | Jugador 1 | Jugador 2 |
|---|---|---|
| Moverse | `W` `A` `S` `D` | Flechas |
| Acción (hablar, confirmar) | `E` | `Intro` |
| Mando | El primero (botón inferior) | El segundo (botón inferior) |

`M` abre el mapa y `Esc` la pausa. En LAN, cada persona puede usar cualquiera de los dos juegos de
teclas. Se cambian en *Proyecto → Configuración del proyecto → Mapa de entrada*.

**En cada ciudad:** busca a quien lleva la exclamación roja, juega a su minijuego para conseguir el
sello (de 1 a 3 estrellas, ganéis o no) y ve a la estación para seguir el viaje. Hay tres postales
escondidas por ciudad. La partida se guarda sola.

Para empezar un minijuego, **los dos tenéis que pulsar vuestra tecla de acción**.

## Jugar con dos portátiles

Los dos deben estar en la misma red, con la misma versión del juego. No hace falta internet.

1. **Portátil A:** *Crear partida en la red local* y empezar o continuar el viaje. Verás un código.
2. **Portátil B:** *Unirse a una partida*, escribir el código y pulsar *Entrar*. Si aparece más de
   una partida, elige antes la correcta. Si no aparece ninguna, escribe la IP que muestra A.

Si B se desconecta, puede volver con el mismo código y se mantiene el progreso. La partida se guarda
en A.

**Si no conecta:** permite Godot (o el juego exportado) en el cortafuegos de A, con los puertos
**UDP 24642** (partida) y **UDP 24643** (búsqueda; también en B). Muchas redes de hoteles, trenes o
invitados impiden que los dispositivos se vean entre sí. En ese caso, usad el punto de acceso de un móvil.

### Quién puede entrar

- El servidor admite **un solo cliente**.
- Ambos portátiles deben demostrar que conocen el **código** (reto-respuesta HMAC-SHA256). El código
  no se envía por la red ni aparece en el anuncio de la partida.
- Con *Aceptar solo el portátil emparejado*, que viene activado, A recuerda el primer portátil que
  entra y rechaza los demás. Para cambiarlo, pulsa *Olvidar el portátil*.

Esto evita que entre otra persona en una red de confianza, pero tiene límites: **el tráfico no va
cifrado**, y el identificador lo declara cada equipo, así que el emparejamiento es un filtro extra y
no sustituye al código. Usa el código generado, que es más difícil de adivinar que uno inventado, y
no abras estos puertos en el router.

## Añadir vuestras fotos

Abre *Álbum de fotos* en el menú o acércate al caballete de una ciudad. Después, pulsa *Añadir fotos*
o arrástralas a la ventana. Se verán en el caballete, en el álbum y en el resumen final.

- Formatos: JPG, PNG y WebP. Las HEIC de iPhone hay que convertirlas antes a JPG.
- El juego guarda una **copia reducida y sin metadatos** (tampoco la ubicación GPS) y endereza las
  fotos de móvil. El original no se toca.
- Las copias se guardan **fuera del repositorio**, así que no se suben a GitHub.
- Por ahora cada portátil tiene sus propias fotos: no se envían al otro.

Las fotos, la partida y el emparejamiento están en esta carpeta:

| Sistema | Carpeta |
|---|---|
| Linux | `~/.local/share/godot/app_userdata/Interrail/` |
| Windows | `%APPDATA%\Godot\app_userdata\Interrail\` |
| macOS | `~/Library/Application Support/Godot/app_userdata/Interrail/` |

## Personalizar el viaje

Para casi todo basta con editar texto:

| Para cambiar… | Edita… |
|---|---|
| Ciudades, orden, transporte, diálogos, colores y preguntas | `data/viaje.json` |
| El plano de una ciudad | `data/mapas/*.txt` ([leyenda](data/mapas/LEYENDA.md)) |
| Los protagonistas y los iconos | los PNG de `assets/sprites/`, o los colores de `tools/generar_arte.py` |
| Los monumentos | `scripts/world/landmarks.gd` |
| El tamaño de los píxeles | `PIXEL_SIZE` en `scripts/world/pixel_view.gd` |

**Transportes:** cada ciudad indica en `salida` cómo se va a la siguiente: `tren`, `bus`, `ferry` o
`avion`. Para añadir un transbordo, usa varios tramos:

```json
"salida": [
  {"medio": "tren", "hasta": {"nombre": "París", "lat": 48.86, "lon": 2.35}},
  {"medio": "tren"}
]
```

`dibujo` es opcional y solo cambia dónde aparece una ciudad en el mapa. Hvar lo usa para no quedar
encima de Split. Los kilómetros siempre se calculan con las coordenadas reales.

### Minijuegos

| `tipo` | En qué consiste | Configuración | Ciudades |
|---|---|---|---|
| `atrapa` | Coger lo bueno y esquivar lo malo | `buenos`, `malos` | Barcelona, Bruselas, Salzburgo, Hvar |
| `carriles` | Cambiar de carril entre obstáculos | `estilo`: `bici`, `nado` o `kayak` | Ámsterdam, Basilea, Split |
| `remo` | Remar a la vez siguiendo el ritmo | — | Estrasburgo, Bled |
| `trivia` | Caminar hasta la respuesta correcta | `preguntas` | Luxemburgo, Zagreb |

Para crear uno nuevo, hereda de `Minigame` (`scripts/minigames/minigame.gd`), regístralo en `TYPES` y
usa su nombre como `tipo`. `catch_game.gd` es un buen ejemplo. Si implementas `pack()` y `unpack()`,
funcionará también en LAN sin escribir código de red.

## Cómo está organizado

```
data/                 Ruta, textos y mapas
assets/               Sprites y texturas
scenes/               Una escena por pantalla (el contenido lo crean los scripts)
scripts/
  autoload/           Siempre cargados:
    game.gd             estado, guardado, cambio de pantalla y sincronización
    net.gd              conexión, código y emparejamiento
    controls.gd         entrada de los dos jugadores, local o en red
    photos.gd           importación de fotos
    overlay.gd          fundidos y avisos
  net/                Búsqueda de partidas por broadcast UDP
  world/              Vista 2.5D, ciudades, monumentos y mapa de Europa
  minigames/          Clase base y minijuegos
  ui/                 Estilo, diálogos y álbum
tests/                Pruebas automáticas
tools/                Generador de arte (Python y Pillow)
```

**Manda el host.** Simula los minijuegos y decide el estado de la partida. El cliente envía sus teclas
y la posición de su personaje, y pide acciones. En un solo portátil se usa el mismo código, sin red.

## Pruebas

En Linux:

```bash
GODOT=/ruta/a/godot tests/run_tests.sh
```

No abren ventanas ni tocan tus datos. Comprueban la ruta, que se pueda llegar a todo en cada mapa, la
importación de fotos, el guardado, el emparejamiento, los minijuegos y la LAN con varios procesos
(búsqueda, código incorrecto y tercer portátil). Ciérralas antes de abrir una partida LAN, y al revés:
usan los mismos puertos. **Pásalas siempre que cambies un mapa o `viaje.json`.**

## Exportar

En Godot, instala las plantillas (*Editor → Administrar plantillas de exportación*) y usa *Proyecto →
Exportar*. Ya hay configuraciones para Linux y Windows, y el resultado se guarda en `build/`. Si creas
otra, pon `data/*.json,data/mapas/*.txt` en el filtro de inclusión: sin él, Godot no incluye los mapas.

## Licencia

Apache 2.0. Consulta [LICENSE](LICENSE).
