# Historial de cambios

<!-- Generado a partir de devlog/entries.json -->

## 0.11.0 · Restablecer la energía · 2026-12-19 · Jugable

El fusible de la biblioteca alimenta el cuadro de servicio. Una persona sostiene la palanca y la otra acciona el interruptor del rellano para liberar la puerta de seguridad.

- **Decisión** — El anfitrión decide el contacto. Sin invitado se puede usar un puente de 30 segundos.
- **Pruebas automáticas** — Recorrido a pie, roles invertidos en ENet local, desconexión y reinicio.
- **Revisión visual** — Revisados los mandos y el cierre con el fundido activo.
- **Pendiente** — Evaluar la coordinación y la presión del infectado en dos equipos.

[Captura del juego](devlog/mansion-110-servicio.webp)

## 0.10.4 · Cuatro muebles a escala humana · 2026-12-19 · Aprobada

El reloj, la butaca, la cómoda y la estantería comparten escala con el superviviente. El fundido aprobado arranca activado.

- **Decisión** — Blender conserva la cámara 2:1, genera cuatro giros y exporta las medidas para Godot.
- **Pruebas automáticas** — Huellas, recorrido, escaleras y ENet local verificados.
- **Revisión visual** — Mismos encuadres antes y después, con comprobación del orden y las sombras.
- **Pendiente** — Afinar más adelante el contraste y la nitidez.

[Captura del juego](devlog/mansion-104-mobiliario.png)

## 0.10.3 · Fundido por estancias · 2026-12-19 · Aprobada

Cada jugador puede activarlo en Opciones. Los interiores se funden al cruzar el umbral.

- **Decisión** — El margen estabiliza el cruce y se muestran ambos desembarcos durante la subida o la bajada.
- **Pruebas automáticas** — Regresiones headless, cámara y dos clientes ENet locales.
- **Revisión visual** — Revisados el fundido, la profundidad de la escalera y la restauración de la imagen a cámara fija.
- **Pendiente** — Valorar la exploración en dos equipos.

## 0.10.2 · Escalera estable y vuelta al dibujo completo · 2026-12-19 · Corregida

Se retira la ocultación dinámica de estancias y se conserva la marcha con WASD. Los laterales abiertos recuperan la silueta junto al tramo.

- **Decisión** — Peldaños y barandillas se ordenan con los actores según su huella. El rellano se sitúa sobre el vestíbulo.
- **Pruebas automáticas** — Movimiento, colisiones y cámara. Validada la corrección gradual de la réplica con ENet local.
- **Revisión visual** — Revisadas subida, bajada, paradas, giros y ambos laterales.
- **Pendiente** — Replantear la ocultación en otra iteración y probar en dos equipos.

[Captura del juego](devlog/mansion-102-union.webp)

## 0.10.1 · Peldaños transitables y estancias en penumbra · 2026-12-19 · Jugable

Se puede parar y cambiar de sentido al subir o bajar. La biblioteca permanece oculta hasta que el vano deja ver parte del interior.

- **Decisión** — Ground conserva la huella y añade altura al dibujo. Cada cámara calcula sus propios recortes.
- **Pruebas automáticas** — Verificados barandillas, cámara, ocultación y sincronización ENet local.
- **Revisión visual** — Revisadas las puertas y la subida con capturas en solitario y cooperativo.
- **Pendiente** — Valorar el recorrido en dos equipos.

[Captura del juego](devlog/mansion-101-escalera.webp)

## 0.10.0 · Primer sector modular de la mansión · 2026-12-19 · Jugable

Vestíbulo, pasillo, biblioteca y servicio comparten materiales y piezas. Una escalera con fundido conecta con el rellano alto.

- **Decisión** — Las plantas se separan en el mundo 2D para conservar la proyección y permitir que cada jugador vea su planta.
- **Pruebas automáticas** — Recorrido, navegación, sincronización entre plantas y regresiones ENet locales.
- **Revisión visual** — Capturas de las cinco zonas y sombra de puerta medida con la linterna.
- **Pendiente** — Probar el recorrido en dos equipos.

[Captura del juego](devlog/mansion-sector.webp)

## 0.9.1 · La misma distancia en ocho direcciones · 2026-12-19 · Implementado

El golpe directo a 0,90 m antes acertaba en vertical y fallaba en horizontal. Ahora falla en los ocho rumbos. La marcha mantiene 2,65 m/s.

- **Decisión** — Conservamos la escala horizontal de 43 unidades por metro y proyectamos las huellas en 2:1.
- **Pruebas automáticas** — Verificados alcances, colisiones, navegación, rescate y ENet local.
- **Revisión visual** — Sin ventanas en HEADLESS.
- **Pendiente** — Valorar el ritmo y el arco de ataque en partida.

## 0.9.0-ambiente · La perspectiva bajo la luz de la mansión · 2026-12-19 · En revisión

La cámara sigue al superviviente entre dos salas. G alterna cuadrícula, materiales y ambiente para comparar el mismo encuadre.

- **Decisión** — Mantenemos la proyección aprobada provisionalmente y el vestíbulo original.
- **Pruebas automáticas** — Verificados paso y navegación. A 0,90 m el golpe alcanza en vertical y falla en horizontal.
- **Revisión visual** — Revisados el recorte de pared, la mesa y cinco resoluciones.
- **Pendiente** — Valorar la atmósfera y el sesgo de las distancias en pantalla.

[Captura del juego](devlog/ambiente-09.png)

## 0.9.0-calibracion · Una cuadrícula para medir la perspectiva · 2026-12-19 · En revisión

Una sala independiente permite comparar los dos actores con puertas, ventana y muebles bajo luz neutra.

- **Decisión** — La cámara de Blender coincide con la proyección 2:1. Conservamos ambos atlas y el vestíbulo jugable.
- **Pruebas automáticas** — Verificados pivotes, colisiones, ruta, movimiento y apuntado.
- **Revisión visual** — Comparadas ambas escenas y medidas la sombra de la estantería y la profundidad de la mesa.
- **Pendiente** — Aprobar las proporciones antes de ampliar la mansión.

[Captura del juego](devlog/calibracion-09.png)

## 0.9.0 · Cuarenta segundos para rescatar · 2026-12-17 · Jugable

El compañero incapacitado puede volver con un cuarto de vida tras mantener E tres segundos. Las nuevas poses y la barra muestran el rescate en ambas vistas.

- **Decisión** — El anfitrión resuelve daño y plazo antes de completar la reanimación. La derrota exige un reinicio manual.
- **Pruebas automáticas** — Verificados impactos en el último instante, reconexión y reinicio ENet.
- **Revisión visual** — Revisadas las poses y la derrota en solitario y dos ventanas.
- **Pendiente** — Valorar el margen de rescate durante un recorrido cooperativo.

[Captura del juego](devlog/reanimacion-09.png)

## 0.8.0 · El civil infectado · 2026-12-17 · Jugable

El infectado arrastra los pies, levanta un brazo antes del zarpazo y cae al recibir daño letal. Siete animaciones usan ocho vistas de Blender.

- **Decisión** — El anfitrión sincroniza el tiempo del ataque. Cada jugador puede ocultar el arco.
- **Pruebas automáticas** — Apuntado sobre la silueta, bloqueo por puertas, daño, caída y regresiones ENet.
- **Revisión visual** — Ciclo grabado en el vestíbulo y revisado con dos ventanas.
- **Pendiente** — Valorar la anticipación en una partida cooperativa.

[Captura del juego](devlog/infectado-08.png)

## 0.7.0 · El superviviente completa sus animaciones · 2026-12-17 · Jugable

El superviviente dispara, recarga, reacciona al daño, cae y usa la mano libre al interactuar. La pistola se ve al llevarla equipada.

- **Decisión** — La recarga sigue el reloj del anfitrión y el disparo anticipado del invitado conserva una sola pose al confirmarse.
- **Pruebas automáticas** — Verificados 1.024 fotogramas, prioridades y regresiones de combate e inventario en ENet.
- **Revisión visual** — Revisadas las poses en el vestíbulo y la recarga y caída en dos ventanas.
- **Pendiente** — Valorar las transiciones en una partida cooperativa prolongada.

[Captura del juego](devlog/recarga-07.png)

## 0.7.0-art.3 · Una postura natural en reposo · 2026-12-17 · Piloto pulido

Las rodillas del superviviente siguen la línea entre caderas y tobillos al estar quieto, incluso al apuntar.

- **Decisión** — La extensión de las piernas y la anchura del apoyo se ajustan por separado. La flexión queda hacia delante.
- **Pruebas automáticas** — Verificadas las 64 celdas estáticas y la coincidencia exacta de las 128 celdas de marcha.
- **Revisión visual** — Revisadas las siluetas de espalda y en tres cuartos dentro del vestíbulo.

[Captura del juego](devlog/postura-07.png)

## 0.7.0-art.2 · Postura y agarre del superviviente · 2026-12-17 · Piloto pulido

El apoyo es más recogido al estar quieto, los muslos tienen una silueta más limpia y la pistola queda en la mano al apuntar.

- **Decisión** — La pose fija la empuñadura a partir de los dedos y el arma sigue el hueso de la mano.
- **Pruebas automáticas** — Verificados agarre, atlas de 192 celdas, colisiones y apuntado en ENet.
- **Revisión visual** — Comparadas las vistas prerenderizadas y revisadas las poses en el vestíbulo.
- **Pendiente** — Revisar el ajuste en una partida antes de ampliar las animaciones.

[Captura del juego](devlog/agarre-07.png)

## 0.7.0-art.1 · Un superviviente en ocho direcciones · 2026-12-17 · Piloto jugable

El superviviente camina y apunta con sprites prerenderizados desde Blender. La chaqueta oliva y la mochila parda se leen bajo las luces del vestíbulo.

- **Decisión** — El esqueleto y el exportador permiten regenerar las vistas con un pivote de suelo común.
- **Pruebas automáticas** — Validada la exportación de 192 celdas y las pruebas de cámara, combate y ENet.
- **Revisión visual** — Revisado junto a la puerta, la mesa y el sillón, con dos ventanas conectadas.
- **Pendiente** — Aprobar escala, estética y animación antes de ampliar el repertorio.

[Captura del juego](devlog/superviviente-07.png)

## 0.6.0 · Hacer sitio en el inventario · 2026-12-16 · Jugable

Cada jugador organiza una cuadrícula de 6 × 4, gira objetos y reparte recursos al soltarlos. La pistola conserva su cargador.

- **Decisión** — El anfitrión confirma cada operación para conservar las cantidades cuando los jugadores compiten por una recogida.
- **Pruebas automáticas** — Validada la recogida parcial, la transferencia, la cerradura, la recarga y la reconexión en ENet.
- **Revisión visual** — Arrastre revisado en solitario e inventarios comprobados en dos ventanas.
- **Pendiente** — Evaluar capacidad y ritmo de gestión en una partida entre dos equipos.

[Captura del juego](devlog/inventario-06.png)

## 0.5.0-tools.1 · Inspección del juego con Godot MCP · 2026-12-16 · Piloto retirado

El piloto de Godot MCP 0.1.2 permitió observar a cada jugador por separado sin abrir el editor. Tras la evaluación, se retiraron su configuración y su copia local.

- **Decisión** — El addon vive en una copia de pruebas. Los puertos del piloto son locales y las pruebas nativas siguen siendo la referencia.
- **Pruebas automáticas** — Verificados Godot 4.8, entradas, depuración y sincronización ENet.
- **Revisión visual** — Capturas reales de anfitrión e invitado.

[Captura del juego](devlog/mcp-piloto.png)

## 0.5.0 · Preparar el golpe · 2026-12-16 · Jugable

El disparo tiene retroceso y un impacto distinguible. La criatura rodea los muebles, avisa antes de atacar y se recupera después. La recarga y el cargador vacío tienen señales propias.

- **Decisión** — El invitado ve su disparo inmediatamente. El anfitrión decide daño y munición.
- **Pruebas automáticas** — Puertas, navegación, golpes evitables y disparos sin duplicados en ENet.
- **Revisión visual** — Revisadas las dos ventanas durante las pruebas.
- **Pendiente** — Valorar ritmo y sonido en una partida.

[Captura del juego](devlog/preparacion-05.png)

## 0.4.2 · Repetir el encuentro · 2026-12-16 · Jugable

El menú de opciones permite volver al inicio del encuentro. Se restauran la criatura, la puerta, la vida y la munición.

- **Decisión** — El anfitrión reinicia para ambos jugadores con la conexión activa. Cada ventana conserva sus ajustes de sonido.
- **Pruebas automáticas** — Verificado en solitario y con dos procesos ENet. Los disparos pendientes del encuentro anterior se descartan.

## 0.4.1 · Disparos desde cualquier ángulo · 2026-12-16 · Corregido

El cursor reconoce el cuerpo visible de la criatura y dirige el disparo a su posición física, también desde los laterales.

- **Decisión** — La trayectoria conserva las colisiones para que una puerta o mueble pueda detener el disparo.
- **Pruebas automáticas** — Ocho direcciones, tres alturas, un fallo deliberado y dos disparos laterales por ENet.
- **Revisión visual** — Revisadas las dos ventanas durante la prueba de red.
- **Pendiente** — Comprobar la sensación del apuntado en una partida real.

## 0.4.0 · El primer encuentro · 2026-12-16 · Prototipo

Dos jugadores pueden enfrentarse a una criatura en el vestíbulo y la estancia contigua. Hay pistola, recarga, salud y munición limitada.

- **Decisión** — El anfitrión resuelve los disparos y el daño para mantener un enemigo compartido.
- **Pruebas automáticas** — Pruebas de combate, puerta, recarga, menú y dos procesos ENet.
- **Revisión visual** — Revisadas las dos cámaras, el HUD y el menú.
- **Pendiente** — Validar el sonido y el manejo en una partida real de dos personas.

[Captura del juego](devlog/combate-04.png)

## 0.3.0 · Dos linternas en el vestíbulo · 2026-12-16 · Jugable

El cooperativo ENet ya funciona en dos ventanas. Cada jugador controla su cámara y linterna. Ambos comparten la puerta.

- **Decisión** — El anfitrión resuelve las colisiones para que ambos vean el mismo resultado.
- **Pruebas automáticas** — Dos procesos verifican el movimiento, las luces, el umbral ocupado y la reconexión del invitado.
- **Revisión visual** — Dos encuadres independientes y marcadores de jugador en ámbar y azul.
- **Pendiente** — Medir la respuesta del invitado entre dos equipos.

[Captura del juego](devlog/cooperativo-03.png)

## 0.2.0 · Una cámara más estable · 2026-12-16 · Jugable

El cuadro y la ventana siguen la pared. El reloj, la cómoda y los sillones ganan volumen. Estrenamos el diario y dos modos de trabajo.

- **Decisión** — La cámara interpola el movimiento entre pasos de física para evitar saltos al desplazarse.
- **Pruebas automáticas** — Seguimiento a 60, 120 y 144 FPS simulados. Sin retrocesos en los píxeles medidos a 144 FPS.
- **Revisión visual** — Perspectiva y encuadre del vestíbulo.
- **Pendiente** — Probar la comodidad en recorridos horizontales y diagonales.

[Captura del juego](devlog/vestibulo-02.png)

## 0.1.0 · El primer vestíbulo · 2026-12-16 · Jugable

Ya se puede recorrer la mansión hasta el rellano, rodear los muebles y cerrar la puerta al volver.

- **Decisión** — Los pies marcan la profundidad y la colisión. Así se puede sustituir el dibujo sin rehacer el movimiento.
- **Pruebas automáticas** — Movimiento, puerta, colisiones y sombra del sillón.
- **Revisión visual** — Vestíbulo y rellano con la linterna encendida.
- **Pendiente** — Partida local para una persona. Falta conectar al segundo jugador.

[Captura del juego](devlog/vestibulo-01.png)
