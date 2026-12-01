# Planning

Plan de trabajo a partir del prototipo (1 de diciembre de 2026). Las fases están ordenadas por
prioridad y cada una termina con algo que se puede jugar. Los tamaños son orientativos:
**S** = una tarde, **M** = un fin de semana, **L** = varios fines de semana.

## 1. Dónde estamos

### Hecho

| Área | Qué hay |
|---|---|
| Viaje | Las 12 paradas (11 ciudades y la vuelta), de Barcelona al resumen final |
| Estilo 2.5D | Mundo 3D pixelado, cámara inclinada, personajes animados y un monumento por ciudad |
| Mapa | Europa en relieve, progreso de la ruta y viajes animados con transbordos |
| Minijuegos | 4 tipos adaptados a 11 ciudades, para dos jugadores |
| Exploración | Diálogos, sellos, estrellas, puntos y 36 postales |
| Fotos | Importar, arrastrar, ver y quitar; se ven en el caballete, el álbum y el final |
| En un portátil | Dos jugadores, con una cámara que se aleja para que quepan los dos |
| LAN | Servidor para 1 cliente, código, emparejamiento, búsqueda automática y reconexión |
| Calidad | Guardado automático, pruebas automáticas y exportación para Linux y Windows |

### Comprobado y pendiente de comprobar

| Comprobado (Linux, Godot 4.7.2) | Sin comprobar |
|---|---|
| Recorrido completo, saltándose la partida de cada minijuego | Los minijuegos con dos personas: **dificultad y estrellas son estimaciones** |
| Cada minijuego termina, con pulsaciones aleatorias | Que sean divertidos |
| Sesión LAN con **dos procesos en el mismo equipo** | **LAN entre dos portátiles**, por wifi y con cortafuegos |
| Código incorrecto y tercer cliente rechazados por red | Emparejamiento entre dos equipos (la lógica sí tiene pruebas) |
| Teclado | Mandos |
| El paquete de datos exportado para Linux arranca | Los ejecutables de Linux y Windows; macOS |
| Importar fotos y corregir su orientación EXIF | El selector de archivos, arrastrar fotos y fotos reales de vuestros móviles |

### Limitaciones conocidas

- No hay sonido ni música.
- Cada portátil tiene sus propias fotos.
- Los dos protagonistas tienen un aspecto genérico.
- Hay pocos tipos de minijuego y se repiten entre ciudades.
- El tráfico LAN no va cifrado. Es aceptable en casa, pero no para jugar por internet.

## 2. Lo que necesitamos de vosotros

El prototipo usa datos provisionales. Esto es lo que más lo acercará a **vuestro** viaje:

- [ ] **Orden de Hvar y Split.** Está como en la lista: Zagreb → Hvar → Split. Para ir a Hvar se pasa
      por el puerto de Split. ¿Fue así?
- [ ] **Transporte de cada trayecto.** Son suposiciones: tren hasta Zagreb, tren y ferry a Hvar, ferry
      a Split y **avión** a Barcelona. ¿Hubo transbordos, buses o trenes nocturnos?
- [ ] **Fechas y noches** en cada ciudad.
- [ ] **Protagonistas:** nombres, pelo, ropa y mochilas.
- [ ] **Una o dos anécdotas por ciudad**, para diálogos, preguntas o minijuegos.
- [ ] **De 3 a 10 fotos por ciudad**, en JPG.
- [ ] **Sistema operativo** de cada portátil.

## 3. Fases

### Fase 1 · Probarlo de verdad (S)

Conviene hacerla antes de añadir nada: los problemas de red o de diversión salen más baratos ahora.

- [ ] Jugar el viaje entero en un portátil y apuntar qué aburre, qué confunde y qué cuesta demasiado.
- [ ] Ajustar velocidades y estrellas (`star_goals()` en cada minijuego).
- [ ] Exportar el juego y pasar la [lista de pruebas](#5-lista-de-pruebas-con-dos-portátiles).
- [ ] Probar dos mandos.

**Terminada cuando** completáis el viaje por LAN sin reiniciar el juego.

### Fase 2 · Que sea vuestro viaje (M)

- [ ] Pasar a `data/viaje.json` los datos del apartado 2.
- [ ] Rediseñar a los protagonistas (`tools/generar_arte.py` o PNG dibujados a mano).
- [ ] Sustituir los diálogos genéricos por anécdotas.
- [ ] Añadir vuestras preguntas («¿Qué perdimos en…?») a los triviales.
- [ ] Importar las fotos y añadir **fecha y pie de foto**.
- [ ] Añadir un diario con una página por ciudad: sello, foto favorita y frase.

**Terminada cuando** alguien que no fue al viaje puede entender cómo fue al jugar.

### Fase 3 · Fotos compartidas en LAN (M)

- [ ] Enviar las fotos por partes, en un canal fiable separado del juego.
- [ ] Comparar hashes para no repetir fotos.
- [ ] Limitar tamaño y cantidad, y validar cada imagen antes de guardarla.
- [ ] Pedir permiso antes de enviar y mostrar el progreso.
- [ ] Exportar e importar el álbum como copia de seguridad.

**Terminada cuando** una foto añadida en A aparece en B sin que el juego dé tirones.

### Fase 4 · Minijuegos con más personalidad (L)

Lo ideal es que cada ciudad tenga el suyo. Propuestas, para cambiarlas según vuestras anécdotas:

| Prioridad | Ciudad | Idea | Tipo |
|---|---|---|---|
| 1 | Entre ciudades | **¡Que se va el tren!** Cruzar la estación hasta el andén correcto | Cooperativo |
| 1 | Todas | **Foto perfecta:** recrear el encuadre de una foto vuestra | Cooperativo |
| 1 | Salzburgo | **Dúo de piano:** cada persona toca la mitad de la melodía | Cooperativo |
| 2 | Todas | **Parejas** con vuestras fotos | Por turnos |
| 2 | Luxemburgo | **Casamatas:** una persona ve el mapa y la otra recorre el laberinto | Cooperativo |
| 2 | Split | **Laberinto del palacio:** encontrarse en el peristilo | Cooperativo |
| 3 | Bruselas | **La gofrería:** preparar pedidos a contrarreloj | Cooperativo |
| 3 | Bled | **La campana:** subir los 99 escalones sin perder el ritmo | Cooperativo |
| 3 | Zagreb | **El funicular:** equilibrar el peso para subir | Cooperativo |

- [ ] Empezar con **un** minijuego de prioridad 1 y probarlo antes de hacer el siguiente.
- [ ] Añadir un modo de práctica en el menú.

**Terminada cuando** hay al menos 7 tipos y ninguno aparece en más de dos ciudades.

### Fase 5 · Ambiente (M)

- [ ] Música por ciudad, efectos y controles de volumen. Solo audio propio o con licencia que permita
      usarlo, citado en `CREDITS.md`.
- [ ] Transeúntes, bicis, tranvías y barcas en movimiento.
- [ ] Hora del día, clima y noche en algunas ciudades.
- [ ] Interiores: el vagón de tren, un hostal o una cafetería.
- [ ] Sustituir poco a poco los monumentos por modelos propios de Blender o con licencia libre (`.glb`).

### Fase 6 · Versión final (S)

- [ ] Opciones: pantalla completa, volumen, teclas y tamaño del texto.
- [ ] Accesibilidad: no depender solo del color y poder bajar la dificultad.
- [ ] Publicar ejecutables en *GitHub Releases*, **sin fotos personales**.
- [ ] Pasar las pruebas en cada *push* con GitHub Actions.
- [ ] Como regalo: una copia privada con la partida y las fotos ya preparadas.

## 4. Decisiones técnicas

| Decisión | Motivo | Cuándo revisarla |
|---|---|---|
| **El host manda** | Evita que los dos portátiles vean partidas distintas | Si se juega por internet con mucho retardo |
| **Cada persona mueve a su personaje en la ciudad** | Responde al instante, y entre dos no importan las trampas | Si hay competición en el mapa |
| **RPC solo en los autoloads** | Siguen disponibles mientras el otro equipo carga una escena | — |
| **Autenticación de Godot con HMAC** | Verifica el código antes de aceptar al otro equipo | Si se juega fuera de casa: añadir DTLS |
| **Ruta en JSON y mapas de texto** | Se editan sin programar y las pruebas los revisan | Si los mapas se quedan cortos: GridMap o escenas |
| **Escenarios creados con código** | Permiten tener 11 ciudades sin modelar cada una | Fase 5, monumento a monumento |
| **Render *Compatibility*** | Funciona con gráficas integradas | Si hacen falta efectos avanzados |
| **Fotos fuera del repositorio** | El repositorio está en GitHub y las fotos son personales | No cambiar |

### Riesgos

| Riesgo | Cómo reducirlo |
|---|---|
| La wifi no deja que los portátiles se vean | IP manual si solo falla la búsqueda; si la red aísla los equipos, punto de acceso del móvil |
| El cortafuegos bloquea la conexión | Puertos en el README; más adelante, un diagnóstico en el menú |
| Versiones distintas en cada portátil | Aumentar `PROTOCOL` en `net.gd` con cada cambio de red: el juego ya avisa si no coincide |
| Subir fotos personales a GitHub | Carpetas en `.gitignore` y revisar `git status` antes de cada commit |
| Querer hacer demasiado | Terminar y probar cada fase antes de empezar otra |
| Parecerse demasiado a un juego existente | Usar solo la técnica 2.5D, con personajes, gráficos, música e interfaz propios |

## 5. Lista de pruebas con dos portátiles

Anotad el sistema operativo, la versión del juego y el tipo de red.

- [ ] B encuentra la partida de A sin escribir la IP.
- [ ] B entra escribiendo la IP.
- [ ] Todo funciona con el router **sin internet**.
- [ ] Todo funciona con el punto de acceso de un móvil.
- [ ] Un código incorrecto muestra un error claro.
- [ ] Un tercer equipo no puede entrar mientras jugáis.
- [ ] Con B emparejado y desconectado, otro equipo con el código correcto tampoco puede entrar.
- [ ] *Olvidar el portátil* permite emparejar otro.
- [ ] Los dos se mueven con fluidez y ven las mismas postales y puntos.
- [ ] Los cuatro tipos de minijuego responden bien en B, sobre todo el **remo**, que depende del ritmo.
- [ ] Si B se desconecta en la ciudad, en un minijuego o durante un viaje, puede volver a entrar.
- [ ] Si A se cierra, B vuelve al menú con un aviso.
- [ ] Al volver a abrir A, *Continuar el viaje* recupera el progreso.

## 6. Próximos pasos

1. Jugar la demo en un portátil y apuntar impresiones.
2. Confirmar el orden de Hvar y Split y los transportes.
3. Probar la LAN con los dos portátiles.
4. Reunir las fotos y anécdotas.
5. Elegir el primer minijuego propio.
