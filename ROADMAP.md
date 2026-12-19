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

## Implementado · 0.6.0

- [x] Cuadrícula individual configurable, arrastre, rotación, pilas con límites y recogida parcial.
- [x] Pistola con cargador por instancia, reserva en la cuadrícula, botiquín, llave y nota.
- [x] Objetos visibles en el escenario y transferencia al soltarlos. La llave abre el acceso al rellano.
- [x] Inventario, recursos del suelo, consumo y cerradura autoritativos para ENet. Recuperación del puesto J2 y reinicio del encuentro.
- [x] Pruebas de geometría, interfaz, conservación de recursos y sincronización entre procesos.

## Implementado · 0.7.0

- [x] Superviviente original prerenderizado desde un modelo editable, con escala y pivote uniformes.
- [x] Reposo, marcha y apuntado en ocho direcciones. La locomoción apuntando reutiliza el ciclo de piernas.
- [x] Generación por lotes de atlas y metadatos, validación de celdas y recurso de animación para Godot.
- [x] Postura estática recogida con rodillas alineadas, silueta limpia en los muslos y agarre de la pistola alineado con la mano.
- [x] Escala, estética y postura del superviviente aprobadas como base.
- [x] Disparo con retroceso de brazos, recarga, reacción al daño, caída y gesto de puerta o recogida.
- [x] Pistola baja y manos libres según equipamiento. La recarga sigue el tiempo del anfitrión y la confirmación del disparo del invitado conserva una sola pose.
- [ ] Evaluar el conjunto completo en una partida prolongada. El segundo superviviente queda para otra iteración.

## Implementado · 0.8.0

- [x] Civil infectado original con ropa deteriorada, silueta asimétrica y siete animaciones en ocho direcciones.
- [x] Preparación, golpe y recuperación sincronizados con la fase de ataque del anfitrión. Reacción al impacto y caída en ambos pares ENet.
- [x] Indicador de ataque configurable por jugador y ajuste del apuntado al fotograma visible con la misma colisión física.
- [ ] Valorar en partida la anticipación por animación y reservar el ajuste de dificultad para el recorrido jugable completo.

## Implementado · 0.9.0

- [x] Estados activo, incapacitado y muerto, con poses específicas y temporizador de rescate.
- [x] Reanimación al mantener E. El anfitrión decide alcance, duración, salud recuperada e interrupciones.
- [x] El plazo continúa durante la desconexión del invitado. La vuelta conserva vida, inventario y estado.
- [x] Derrota en solitario y cooperativo, con reinicio manual y salida al menú.
- [ ] Evaluar el plazo y la exposición del compañero durante un recorrido cooperativo completo.

## Estudio de perspectiva sobre 0.9.0

- [x] Sala de calibración aislada, dos orientaciones de puerta, muebles, cuadrícula y actores actuales. Verificados los ejes y los pivotes con la cámara de producción.
- [x] Proyección 2:1 aprobada. Conservados la cámara de producción y los atlas.
- [x] Estudio con anexo transitable, tres vistas, seguimiento y recorte de pared. Medidos el escalado de ventana y el efecto de la física de pantalla.
- [x] Aprobada la dirección artística de la sala con materiales, luz nocturna y anexo.

## Implementado · 0.9.1

- [x] Conversión común entre planta y pantalla. Movimiento, huellas, navegación, combate, percepción, interacción y rescate con distancias físicas coherentes.
- [x] Pruebas en ocho rumbos, cruce del anexo y regresión ENet local.

## Implementado · 0.10.0

- [x] Vestíbulo, pasillo, biblioteca y cuarto de servicio construidos con piezas reutilizables en la proyección aprobada.
- [x] Escalera bidireccional y rellano alto con cambio de planta decidido por el anfitrión.
- [x] Cámaras y recortes locales, sombras de linterna y rutas del infectado entre las estancias de planta baja.
- [x] Recorrido en solitario, dos clientes ENet locales en plantas distintas, regresiones y capturas reales.
- [ ] Evaluar el recorrido completo en dos equipos y decidir qué estancias ampliar.

## Implementado · 0.10.1

- [x] Tramo transitable con WASD, barandillas físicas, cotas de los peldaños y cámara continua.
- [x] Prueba de ocultación dinámica a través de vanos. Retirada en 0.10.2 tras la revisión visual.
- [x] Pruebas de parada, inversión, colisiones y separación por estancia o planta en ENet local.
- [ ] Valorar el ritmo de exploración y la legibilidad al cruzarse en la escalera desde dos equipos.

## Corregido · 0.10.2

- [x] Suelos y mobiliario estables al caminar por las estancias. Se conserva la oclusión de fachadas y puertas de la primera versión modular.
- [x] Laterales abiertos, peldaños y barandillas ordenados por su huella y rellano separado en pantalla de la biblioteca.
- [x] Revisión visual de subida, bajada, parada, giro y paso por ambos laterales.
- [ ] Revisar el recorrido en dos equipos.

## Aprobado · 0.10.3

- [x] Fundido local por estancias con margen en los umbrales y ambos desembarcos visibles desde los peldaños. Activado al iniciar desde 0.10.4, con interruptor en Opciones.
- [x] Regresión de cámara, profundidad, colisiones y ENet local. Comparación de la imagen al volver al dibujo completo.
- [ ] Valorar si el fundido ayuda a mantener el misterio en una partida cooperativa en dos equipos.

## Aprobado · 0.10.4

- [x] Reloj de pie, butaca, cómoda y estantería originales a escala humana, con cuatro giros desde Blender y medidas físicas de autoría.
- [x] Primera integración en vestíbulo, biblioteca y rellano, con comparación en el mismo encuadre que 0.10.3.
- [x] Aprobadas las cuatro piezas y el método de producción. El contraste y la nitidez quedan para un ajuste posterior.

## Implementado · 0.11.0

- [x] Nota de mantenimiento, fusible en la biblioteca y cierre de seguridad en el cuarto de servicio existente.
- [x] Palanca e interruptor en plantas distintas con pilotos, sonidos y puente temporal para jugar en solitario.
- [x] Recorrido a pie, autoridad del anfitrión, roles invertidos, desconexión y reinicio verificados en ENet local.
- [ ] Evaluar el ritmo de la separación y la coordinación con el infectado activo en dos equipos.

## Siguiente prueba propuesta

El menú de opciones permite reiniciar el encuentro en solitario o desde la ventana del anfitrión en cooperativo. La acción restaura la escena y conserva la conexión y el audio local.

Jugar en dos equipos en la misma red. Evaluar el retardo de J2, el tiempo que se permanece expuesto al reorganizar la cuadrícula y las decisiones al repartir munición y botiquines. La prueba por Internet queda pendiente.

## Pendiente de evaluar

- Legibilidad de la silueta detrás de muebles altos y precisión de los oclusores 2D a la altura de la mano.
- Percepción de velocidad, intensidad del haz y comodidad del seguimiento de cámara.
- Bucle de exploración tras evaluar el primer objetivo cooperativo.
- Animaciones definitivas, sonido, criaturas y progresión quedan para iteraciones futuras. Balancear daño, tiempos de ataque y distribución de recursos tras probar un recorrido completo.
