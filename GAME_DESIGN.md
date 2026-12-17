# Diseño del juego

## Objetivo confirmado

Survival horror clásico cooperativo para dos amigos en línea. El proyecto sirve para aprender, experimentar y jugar en privado. La primera ambientación es una mansión antigua abandonada. Una amenaza biológica y sus mutaciones serán la fuente del peligro.

La referencia de ritmo es Resident Evil. Queremos que cada desplazamiento tenga un coste potencial y que la cooperación influya en las decisiones. La cámara mantiene un ángulo fijo y sigue individualmente al jugador local.

## Qué se puede jugar ahora

Una o dos personas pueden recorrer el vestíbulo, dirigir su haz independientemente del movimiento, apagar la linterna, rodear los muebles y cruzar una puerta compartida. Cada una tiene su propia cámara. La acción contextual depende de la distancia y comprueba que ningún jugador ocupe el umbral antes de cerrar. El rellano permite volver a entrar. No hay condición de victoria ni derrota.

El primer encuentro añade una pistola, munición limitada y una criatura lenta con visión, oído y ataque cercano. El jugador apunta manteniendo el botón derecho y se desplaza más despacio. La criatura recuerda durante unos segundos dónde vio u oyó a un jugador. Al agotar la vida el superviviente cae y queda inmóvil. La recuperación y las condiciones de derrota siguen pendientes.

El disparo fija brevemente la orientación de la pose. La recarga visual sigue el tiempo restante del anfitrión, tanto quieto como al caminar. Una reacción de daño puede cubrirla brevemente y la animación retoma la fase real si la recarga sigue activa. El daño interrumpe el gesto que se está viendo. Un disparo aceptado tras el golpe toma el control de la pose para mostrar el destello con el arma levantada. Abrir la puerta y recoger un objeto muestran un gesto al confirmarse la acción.

La criatura anuncia el golpe al levantar el brazo, se compromete con una dirección y queda expuesta mientras recupera el equilibrio. El jugador puede apartarse con el movimiento habitual y ocultar el arco de aviso desde Opciones. Los impactos frenan brevemente su marcha. La intención es que la distancia ganada sirva para recargar, cambiar de posición o dejar espacio al compañero. En cooperativo, el anfitrión decide la fase del ataque y el invitado la usa para mostrar el fotograma correspondiente.

La primera versión de ENet se ha probado en dos ventanas del mismo equipo. El anfitrión conserva la partida si se marcha el invitado. Si este vuelve, aparece de nuevo en el vestíbulo con la vida y el inventario guardados para el puesto J2. Se sincronizan los recursos del suelo y la puerta. Falta validar la experiencia en dos equipos.

La primera prueba consiste en seguir el rastro hasta la puerta y volver a oscuras. Interesa comprobar si se entiende dónde caminar, si se distingue qué bloquea el paso y si el personaje sigue siendo legible al pasar detrás del mobiliario.

## Inventario espacial confirmado

El inventario toma como referencia la organización espacial del maletín de Resident Evil 4. Cada jugador gestiona su propia cuadrícula de 6 × 4. El tamaño configurable de cada objeto, su orientación y los límites de pila condicionan lo que cabe. Al recoger se rellenan primero las pilas compatibles y después se prueban huecos y orientaciones. Las piezas existentes conservan su posición.

La pistola ocupa 3 × 2, la munición 2 × 1, el botiquín 2 × 2, la llave 1 × 1 y la nota 2 × 1. La pistola conserva su cargador al cambiar de manos. La reserva sale de las pilas del inventario cuando termina la recarga. El botiquín se consume al curar, la llave se gasta al abrir por primera vez y la nota se puede examinar para leerla.

Abrir el inventario deja al personaje expuesto. Para compartir recursos, se puede soltar una pila o una porción separada sobre suelo libre. El anfitrión decide quién recoge primero, cuánto cabe y qué cambia de manos. La capacidad inicial, la curación y los límites de pila son provisionales. Queda por probar cómo afectan al ritmo y a las decisiones entre dos personas.

## Alcance confirmado para más adelante

- Validar las partidas entre dos equipos y evaluar el retardo de los controles del invitado.
- Exploración de estancias conectadas, puzles y cooperación.
- Encuentros con criaturas y decisiones tácticas sobre munición y otros recursos escasos.

## Preguntas de diseño

El bucle principal sigue pendiente. Una primera hipótesis sería explorar juntos, separarse para alcanzar dos mecanismos y reagruparse al abrir un acceso. Probar primero si ambos pueden comunicarse y entender los cambios de luz y de puerta desde cámaras distintas.

Queda por decidir si conviene incentivar la separación, qué recursos merece la pena repartirse, cómo se recupera a un compañero y qué consecuencias tiene quedarse sin luz. Ninguna de estas opciones se da por aprobada.
