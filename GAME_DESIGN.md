# Diseño del juego

## Objetivo confirmado

Survival horror clásico cooperativo para dos amigos en línea. El proyecto sirve para aprender, experimentar y jugar en privado. La primera ambientación es una mansión antigua abandonada. Una amenaza biológica y sus mutaciones serán la fuente del peligro.

La referencia de ritmo es Resident Evil. Queremos que cada desplazamiento tenga un coste potencial y que la cooperación influya en las decisiones. La cámara mantiene un ángulo fijo y sigue individualmente al jugador local.

## Qué se puede jugar ahora

Una o dos personas pueden recorrer el vestíbulo, el pasillo, la biblioteca y el cuarto de servicio. Cada una tiene su cámara y dirige su haz independientemente del movimiento. La llave abre la puerta del pasillo. Antes de cerrar una puerta, el anfitrión comprueba que el umbral esté libre. El primer objetivo del encuentro es restablecer la energía y abrir la puerta de seguridad.

El primer encuentro añade una pistola, munición limitada y una criatura lenta con visión, oído y ataque cercano. El jugador apunta manteniendo el botón derecho y se desplaza más despacio. La criatura recuerda durante unos segundos dónde vio u oyó a un jugador. En solitario, perder toda la vida provoca la derrota.

El disparo fija brevemente la orientación de la pose. La recarga visual sigue el tiempo restante del anfitrión, tanto quieto como al caminar. Una reacción de daño puede cubrirla brevemente y la animación retoma la fase real si la recarga sigue activa. El daño interrumpe el gesto que se está viendo. Un disparo aceptado tras el golpe toma el control de la pose para mostrar el destello con el arma levantada. Abrir la puerta y recoger un objeto muestran un gesto al confirmarse la acción.

La criatura anuncia el golpe al levantar el brazo, se compromete con una dirección y queda expuesta mientras recupera el equilibrio. El jugador puede apartarse con el movimiento habitual y ocultar el arco de aviso desde Opciones. Los impactos frenan brevemente su marcha. La intención es que la distancia ganada sirva para recargar, cambiar de posición o dejar espacio al compañero. En cooperativo, el anfitrión decide la fase del ataque y el invitado la usa para mostrar el fotograma correspondiente.

La primera versión de ENet se ha probado en dos ventanas del mismo equipo. El anfitrión conserva la partida si se marcha el invitado y sincroniza los recursos del suelo y la puerta. Falta validar la experiencia en dos equipos.

## Plantas de la mansión

La escalera del vestíbulo lleva a un rellano alto. Se recorre con WASD, con espacio para parar, volver sobre los peldaños y cruzarse cuando las huellas dejan paso. Las barandillas delimitan el tramo en planta. El anfitrión resuelve las colisiones y el invitado interpola la misma trayectoria. La cámara acompaña la pendiente mientras los pies siguen las cotas de los peldaños.

El infectado actual recorre la planta baja por los pasos abiertos. Los disparos, la percepción, las recogidas y los rescates distinguen la planta baja, el tramo y el rellano. La marcha y la colisión del personaje mantienen la escala de `Ground`.

La visibilidad por estancias está aprobada y empieza activada en cada cámara. Opciones conserva el interruptor local para comparar el dibujo completo durante el desarrollo. Cada jugador ve el interior de su estancia. Al adentrarse unos centímetros tras un umbral, la vista funde simultáneamente la estancia anterior y la nueva durante 300 ms. Entre peldaños quedan visibles el vestíbulo y el rellano. Las puertas mantienen el bloqueo físico y las sombras de linterna.

## Restablecer la energía · 0.11.0

La nota de mantenimiento da las instrucciones. El fusible obliga a entrar en la biblioteca, por donde patrulla el infectado. Una vez instalado, el cuadro de servicio y el interruptor del rellano obligan a ocupar plantas distintas. El contacto se mantiene con **E** mientras el jugador siga al alcance, quieto y activo. Un golpe abre el circuito. El interruptor solo funciona durante el contacto. El suministro queda enclavado y libera la puerta que protege el botiquín de servicio.

El anfitrión resuelve la recogida, el consumo y el cierre. Si J2 se desconecta llevando el fusible, el repuesto vuelve a la biblioteca. Sin invitado se puede activar un puente de 30 segundos y recorrer la escalera. El fusible instalado se conserva si el puente caduca. Al reiniciar vuelven el fusible, la corriente cortada y la puerta cerrada.

## Incapacitación y derrota

En cooperativo, el jugador que pierde toda la vida se queda inmóvil y dispone de 40 segundos iniciales para recibir ayuda. Su linterna se apaga y la recarga pendiente se cancela. El compañero activo puede acercarse y mantener E durante 3 segundos para devolverle un 25 % de la vida máxima. Se recupera en el lugar de la caída y la reanimación es gratuita. El rescate tiene prioridad sobre la puerta y los objetos cuando el compañero está al alcance y hay paso directo. Soltar E, alejarse o recibir daño cancela el intento. Tras un golpe, el rescatador suelta la tecla antes de retomarlo.

El anfitrión resuelve primero el daño y el plazo de rescate y luego el progreso de la reanimación. Si ambos caen, o si vence el plazo de uno de ellos, la derrota detiene el encuentro. Cada jugador puede volver al menú y el anfitrión puede reiniciar para ambos.

Las reglas cooperativas entran en vigor al conectarse el primer invitado. Al salir un invitado activo, se conserva su vida e inventario para el puesto J2. Si se desconecta incapacitado, su cuerpo y el tiempo restante siguen en la escena. El anfitrión puede reanimarlo antes de que vuelva. El resultado del encuentro se conserva hasta que el anfitrión lo reinicie.

La primera prueba consiste en seguir el rastro hasta la puerta y volver a oscuras. Interesa comprobar si se entiende dónde caminar, si se distingue qué bloquea el paso y si el personaje sigue siendo legible al pasar detrás del mobiliario.

## Inventario espacial confirmado

El inventario toma como referencia la organización espacial del maletín de Resident Evil 4. Cada jugador gestiona su propia cuadrícula de 6 × 4. El tamaño configurable de cada objeto, su orientación y los límites de pila condicionan lo que cabe. Al recoger se rellenan primero las pilas compatibles y después se prueban huecos y orientaciones. Las piezas existentes conservan su posición.

La pistola ocupa 3 × 2, la munición 2 × 1, el botiquín 2 × 2, la llave 1 × 1 y la nota 2 × 1. La pistola conserva su cargador al cambiar de manos. La reserva sale de las pilas del inventario cuando termina la recarga. El botiquín se consume al curar, la llave se gasta al abrir por primera vez y la nota se puede examinar para leerla.

Abrir el inventario deja al personaje expuesto. Para compartir recursos, se puede soltar una pila o una porción separada sobre suelo libre. El anfitrión decide quién recoge primero, cuánto cabe y qué cambia de manos. La capacidad inicial, la curación y los límites de pila son provisionales. Queda por probar cómo afectan al ritmo y a las decisiones entre dos personas.

## Distancias en planta · 0.9.1

La proyección 2:1 acorta visualmente la profundidad a la mitad. Conservamos como referencia la escala horizontal de 43 unidades por metro y los valores configurados. Caminar en vertical recorre menos píxeles por segundo con la misma velocidad física. WASD conserva los rumbos de pantalla.

| Magnitud | 0.9.0 horizontal | 0.9.0 vertical | 0.9.1 en los ocho rumbos |
|---|---:|---:|---:|
| Marcha | 2,65 m/s | 5,30 m/s | 2,65 m/s |
| Alcance directo del golpe | 0,56 m | 1,12 m | 0,56 m |
| Golpe a 0,90 m sin avance | Falla | Acierta | Falla |
| Longitud máxima del rayo | 7,44 m | 14,88 m | 7,44 m |
| Lado de una celda A* | 0,33 m | 0,65 m | 0,33 m |

El golpe compara los pies de ambos actores en cada paso de la embestida. El arco dibuja el sector de ese instante. El disparo alcanza la primera huella que corta el rayo. El anfitrión usa la misma métrica para perseguir, detectar, recoger, soltar, abrir y reanimar. Queda por valorar el ritmo en partida antes de ajustar la dificultad.

## Alcance confirmado para más adelante

- Validar las partidas entre dos equipos y evaluar el retardo de los controles del invitado.
- Exploración de estancias conectadas, puzles y cooperación.
- Encuentros con criaturas y decisiones tácticas sobre munición y otros recursos escasos.

## Preguntas de diseño

El bucle principal sigue pendiente. El objetivo de energía permite evaluar cómo se siente explorar juntos, separarse para alcanzar los mecanismos y reunirse ante el acceso. Queda por probar cómo se comunican dos jugadores y si entienden las señales desde cámaras distintas.

Queda por decidir si conviene incentivar la separación, qué recursos merece la pena repartirse, qué consecuencias tiene quedarse sin luz. Ninguna de estas opciones se da por aprobada.
