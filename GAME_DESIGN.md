# Diseño del juego

## Objetivo confirmado

Survival horror clásico cooperativo para dos amigos en línea. El proyecto sirve para aprender, experimentar y jugar en privado. La primera ambientación es una mansión antigua abandonada. Una amenaza biológica y sus mutaciones serán la fuente del peligro.

La referencia de ritmo es Resident Evil. Queremos que cada desplazamiento tenga un coste potencial y que la cooperación influya en las decisiones. La cámara mantiene un ángulo fijo y sigue individualmente al jugador local.

## Qué se puede jugar ahora

Una o dos personas pueden recorrer el vestíbulo, dirigir su haz independientemente del movimiento, apagar la linterna, rodear los muebles y cruzar una puerta compartida. Cada una tiene su propia cámara. La acción contextual depende de la distancia y comprueba que ningún jugador ocupe el umbral antes de cerrar. El rellano permite volver a entrar. El prototipo tiene condiciones de derrota. La victoria sigue por definir.

El primer encuentro añade una pistola, munición limitada y una criatura lenta con visión, oído y ataque cercano. El jugador apunta manteniendo el botón derecho y se desplaza más despacio. La criatura recuerda durante unos segundos dónde vio u oyó a un jugador. En solitario, perder toda la vida provoca la derrota.

El disparo fija brevemente la orientación de la pose. La recarga visual sigue el tiempo restante del anfitrión, tanto quieto como al caminar. Una reacción de daño puede cubrirla brevemente y la animación retoma la fase real si la recarga sigue activa. El daño interrumpe el gesto que se está viendo. Un disparo aceptado tras el golpe toma el control de la pose para mostrar el destello con el arma levantada. Abrir la puerta y recoger un objeto muestran un gesto al confirmarse la acción.

La criatura anuncia el golpe al levantar el brazo, se compromete con una dirección y queda expuesta mientras recupera el equilibrio. El jugador puede apartarse con el movimiento habitual y ocultar el arco de aviso desde Opciones. Los impactos frenan brevemente su marcha. La intención es que la distancia ganada sirva para recargar, cambiar de posición o dejar espacio al compañero. En cooperativo, el anfitrión decide la fase del ataque y el invitado la usa para mostrar el fotograma correspondiente.

La primera versión de ENet se ha probado en dos ventanas del mismo equipo. El anfitrión conserva la partida si se marcha el invitado y sincroniza los recursos del suelo y la puerta. Falta validar la experiencia en dos equipos.

## Incapacitación y derrota

En cooperativo, el jugador que pierde toda la vida se queda inmóvil y dispone de 40 segundos iniciales para recibir ayuda. Su linterna se apaga y la recarga pendiente se cancela. El compañero activo puede acercarse y mantener E durante 3 segundos para devolverle un 25 % de la vida máxima. Se recupera en el lugar de la caída y la reanimación es gratuita. El rescate tiene prioridad sobre la puerta y los objetos cuando el compañero está al alcance y hay paso directo. Soltar E, alejarse o recibir daño cancela el intento. Tras un golpe, el rescatador suelta la tecla antes de retomarlo.

El anfitrión resuelve primero el daño y el plazo de rescate y luego el progreso de la reanimación. Si ambos caen, o si vence el plazo de uno de ellos, la derrota detiene el encuentro. Cada jugador puede volver al menú y el anfitrión puede reiniciar para ambos.

Las reglas cooperativas entran en vigor al conectarse el primer invitado. Al salir un invitado activo, se conserva su vida e inventario para el puesto J2. Si se desconecta incapacitado, su cuerpo y el tiempo restante siguen en la escena. El anfitrión puede reanimarlo antes de que vuelva. El resultado del encuentro se conserva hasta que el anfitrión lo reinicie.

La primera prueba consiste en seguir el rastro hasta la puerta y volver a oscuras. Interesa comprobar si se entiende dónde caminar, si se distingue qué bloquea el paso y si el personaje sigue siendo legible al pasar detrás del mobiliario.

## Inventario espacial confirmado

El inventario toma como referencia la organización espacial del maletín de Resident Evil 4. Cada jugador gestiona su propia cuadrícula de 6 × 4. El tamaño configurable de cada objeto, su orientación y los límites de pila condicionan lo que cabe. Al recoger se rellenan primero las pilas compatibles y después se prueban huecos y orientaciones. Las piezas existentes conservan su posición.

La pistola ocupa 3 × 2, la munición 2 × 1, el botiquín 2 × 2, la llave 1 × 1 y la nota 2 × 1. La pistola conserva su cargador al cambiar de manos. La reserva sale de las pilas del inventario cuando termina la recarga. El botiquín se consume al curar, la llave se gasta al abrir por primera vez y la nota se puede examinar para leerla.

Abrir el inventario deja al personaje expuesto. Para compartir recursos, se puede soltar una pila o una porción separada sobre suelo libre. El anfitrión decide quién recoge primero, cuánto cabe y qué cambia de manos. La capacidad inicial, la curación y los límites de pila son provisionales. Queda por probar cómo afectan al ritmo y a las decisiones entre dos personas.

## Medición de distancias · evaluación previa al mapa modular

La escena de prueba conserva la física en pantalla. Un desplazamiento de pies (dx, dy) equivale en planta a `sqrt(dx² + 4 dy²) / 43` metros. La proyección acorta la profundidad y las distancias del juego siguen medidas en píxeles. La comparación usa los ejes de pantalla, no las diagonales simétricas de las paredes.

| Magnitud | Horizontal | Vertical |
|---|---:|---:|
| Marcha a 114 px/s | 2,65 m/s | 5,30 m/s |
| Alcance del golpe de 24 px | 0,56 m | 1,12 m |
| Longitud máxima del rayo de 320 px | 7,44 m | 14,88 m |
| Paso de la rejilla AStar de 14 px | 0,33 m | 0,65 m |

El ensayo a 0,90 m con línea de visión despejada registra un golpe vertical y un fallo horizontal. La ruta esquiva la pared y cruza el paso, pero el coste, la holgura y el muestreo se calculan en pantalla. Esto puede favorecer recorridos en profundidad y afectar a pasos estrechos. La velocidad aparente en pantalla sigue siendo uniforme.

**Propuesta pendiente.** Comparar la respuesta actual con distancias y velocidades medidas en planta antes de fijar anchos mínimos y equilibrar encuentros. Evaluar juntas las huellas, la navegación y las acciones de ambos actores. Cambiar solo el alcance dejaría el desplazamiento y la separación física con una escala diferente. No se han modificado los controles, el combate ni la red.

## Alcance confirmado para más adelante

- Validar las partidas entre dos equipos y evaluar el retardo de los controles del invitado.
- Exploración de estancias conectadas, puzles y cooperación.
- Encuentros con criaturas y decisiones tácticas sobre munición y otros recursos escasos.

## Preguntas de diseño

El bucle principal sigue pendiente. Una primera hipótesis sería explorar juntos, separarse para alcanzar dos mecanismos y reagruparse al abrir un acceso. Probar primero si ambos pueden comunicarse y entender los cambios de luz y de puerta desde cámaras distintas.

Queda por decidir si conviene incentivar la separación, qué recursos merece la pena repartirse, qué consecuencias tiene quedarse sin luz. Ninguna de estas opciones se da por aprobada.
