# Diseño del juego

## Objetivo confirmado

Survival horror clásico cooperativo para dos amigos en línea. El proyecto sirve para aprender, experimentar y jugar en privado. La primera ambientación es una mansión antigua abandonada. Una amenaza biológica y sus mutaciones serán la fuente del peligro.

La referencia de ritmo es Resident Evil. Queremos que cada desplazamiento tenga un coste potencial y que la cooperación influya en las decisiones. La cámara mantiene un ángulo fijo y sigue individualmente al jugador local.

## Qué se puede jugar ahora

Una o dos personas pueden recorrer el vestíbulo, dirigir su haz independientemente del movimiento, apagar la linterna, rodear los muebles y cruzar una puerta compartida. Cada una tiene su propia cámara. La acción contextual depende de la distancia y comprueba que ningún jugador ocupe el umbral antes de cerrar. El rellano permite volver a entrar. No hay condición de victoria ni derrota.

El primer encuentro añade una pistola, munición limitada y una criatura lenta con visión, oído y ataque cercano. El jugador apunta manteniendo el botón derecho y se desplaza más despacio. La criatura recuerda durante unos segundos dónde vio u oyó a un jugador. Al agotar la vida el superviviente queda inmóvil. La recuperación y las condiciones de derrota siguen pendientes.

La criatura anuncia el golpe, se compromete con una dirección y queda expuesta durante la recuperación. El jugador puede apartarse con el movimiento habitual. Los impactos frenan brevemente su marcha. La intención es que la distancia ganada sirva para recargar, cambiar de posición o dejar espacio al compañero.

La primera versión de ENet se ha probado en dos ventanas del mismo equipo. El anfitrión conserva la partida si se marcha el invitado. Si este vuelve, aparece de nuevo en el vestíbulo y recibe el estado actual de la puerta. Falta validar la experiencia en dos equipos.

La primera prueba consiste en seguir el rastro hasta la puerta y volver a oscuras. Interesa comprobar si se entiende dónde caminar, si se distingue qué bloquea el paso y si el personaje sigue siendo legible al pasar detrás del mobiliario.

## Alcance confirmado para más adelante

- Validar las partidas entre dos equipos y evaluar el retardo de los controles del invitado.
- Exploración de estancias conectadas, inventario limitado, puzles y cooperación.
- Encuentros con criaturas y decisiones tácticas sobre munición y otros recursos escasos.

## Preguntas de diseño

El bucle principal sigue pendiente. Una primera hipótesis sería explorar juntos, separarse para alcanzar dos mecanismos y reagruparse al abrir un acceso. Probar primero si ambos pueden comunicarse y entender los cambios de luz y de puerta desde cámaras distintas.

Queda por decidir si conviene incentivar la separación, qué se comparte del inventario, cómo se recupera a un compañero y qué consecuencias tiene quedarse sin luz. Ninguna de estas opciones se da por aprobada.
