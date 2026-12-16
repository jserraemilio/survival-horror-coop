# Hoja de ruta

## Implementado · Prototipo local 01

- [x] Godot 4.8 estándar, renderizador Compatibility, GDScript y repositorio Git local.
- [x] Vestíbulo con suelo, paredes, muebles, puerta y rellano. Gráficos originales provisionales generados por código.
- [x] Movimiento en ocho direcciones, aceleración, frenado, orientación por ratón y cámara local con límites.
- [x] Colisión por los pies y ordenación por Y. Linterna con sombras, ambiente oscuro y focos cálidos.
- [x] Interacción por proximidad. La puerta cambia su colisión y oclusión al abrirse y evita cerrarse sobre cualquier actor del grupo de jugadores.
- [x] Pruebas reproducibles de movimiento, interacción y colisión. La variante gráfica compara la iluminación con y sin un oclusor.

## Implementado · 0.2.0

- [x] Cuadro y ventana alineados con las paredes. Reloj, cómoda y sillones con volumen y colisiones ajustadas.
- [x] Seguimiento interpolado de cámara y mediciones de desplazamiento en tres direcciones.
- [x] Preferencia local HEADLESS/PREVIEW, lanzadores de Windows y [diario visual](devlog/index.html) generado desde JSON.

## Implementado · 0.3.0

- [x] Partida ENet de dos jugadores en ventanas independientes con `play-coop.bat`. Alojamiento y conexión por IP desde la terminal.
- [x] El anfitrión calcula el movimiento, las colisiones y la puerta. Ambos ven los haces y la orientación del compañero.
- [x] Entrada, desconexión y nueva entrada del invitado. Pruebas automáticas entre procesos en el mismo PC.

## Implementado · 0.4.0

- [x] Pistola semiautomática, salud, recarga y munición limitada, con HUD y efectos provisionales.
- [x] Criatura con detección visual, reacción a disparos, persecución, ataque y muerte. Nueva estancia conectada.
- [x] Daño y munición calculados por el anfitrión y replicados al invitado. Prueba de impactos de ambos jugadores en dos procesos ENet.
- [x] Menú y opciones locales de volumen y silencio. Volumen inicial al 50 %.

La respuesta del apuntado y el sonido provisional siguen pendientes de valoración en una partida real.

## Corregido · 0.4.1

- [x] Los disparos apuntados a la silueta visible de la criatura usan su posición física. Probados ocho ángulos, tres alturas y bloqueo por la puerta, además de disparos laterales desde ambos pares ENet.

## Implementado · 0.5.0

- [x] Retroceso y destello, reacción del enemigo y sonidos distintos para disparo, impacto, recarga y cargador vacío.
- [x] Preparación, golpe y recuperación, con rutas alrededor del mobiliario y la puerta. Se esquiva mediante el movimiento habitual.
- [x] El invitado puede mostrar el disparo inmediatamente. El anfitrión confirma el daño y la munición una sola vez por solicitud de disparo.

## Siguiente prueba propuesta

El menú de opciones permite reiniciar el encuentro en solitario o desde la ventana del anfitrión en cooperativo. La acción restaura la escena y conserva la conexión y el audio local.

Jugar en dos equipos en la misma red. Evaluar el retardo de J2 y la estabilidad al abrir y cruzar la puerta con los dos personajes. La prueba por Internet queda pendiente.

## Pendiente de evaluar

- Legibilidad de la silueta detrás de muebles altos y precisión de los oclusores 2D a la altura de la mano.
- Percepción de velocidad, intensidad del haz y comodidad del seguimiento de cámara.
- Segunda estancia, primer puzle cooperativo y bucle de exploración. El orden depende de la prueba de red.
- Animaciones definitivas, sonido, criaturas, combate, recursos, inventario y progresión quedan para iteraciones futuras.
