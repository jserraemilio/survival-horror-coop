# Dirección artística

[Referencia visual principal](references/concept.png)

## Lectura de la referencia

El vestíbulo se reconoce por el contraste entre el marco negro exterior y pequeñas zonas habitables. La puerta central interrumpe el zócalo de madera y abre una segunda profundidad de baldosas más frías. Un reloj alto, una biblioteca, una escalera y muebles bajos dan pistas sobre las dimensiones humanas del espacio. El rastro oscuro cruza la alfombra desgastada y sugiere un recorrido.

Los apliques y la lámpara bañan zonas concretas de ámbar. Los haces más claros atraviesan la penumbra sin eliminarla. En las zonas sin luz se conservan siluetas y diferencias de material. La pared frontal se ve casi recta y las laterales se acortan. Las verticales permanecen verticales.

Los dos supervivientes tienen proporciones adultas, ropa práctica y posturas tensas. Sus retratos e indicadores ocupan esquinas. Esa interfaz pertenece a la referencia y aún queda por diseñar la nuestra.

## Dirección confirmada

- Pixel art detallado y realista, sin exagerar cabeza y manos. Trabajar las siluetas antes del detalle.
- Perspectiva isométrica fija en 2D. Reservar un primer plano recortado que permita leer los pies.
- Maderas pardas, empapelado sucio, granates apagados y latón envejecido. Reservar los tonos fríos para la oscuridad y la luz exterior.
- De Holstin interesa el volumen del píxel iluminado, de Darkwood la incertidumbre fuera del haz y de Project Zomboid la lectura espacial de los objetos. Crear diseños originales.

## Calibración geométrica · proyección 2:1 aprobada

La [sala independiente](tests/calibration/room.tscn) estudia cómo comparten ejes los cerramientos, el pavimento y los muebles en [Project Zomboid](https://projectzomboid.com/blog/content/uploads/2023/06/Hong-1024x469.png). De [Holstin](https://cdn.htmr.kr/uploads/news/03_2023-09-04-123922_myqp.jpg) interesa la separación de planos por luz y valor. El concepto original orienta la atmósfera. Las capturas externas y sus URL se guardan localmente en `references/external/`, fuera del juego y del repositorio.

### Diagnóstico del vestíbulo

- En `tools/draw.mjs`, las juntas del suelo usan `x + 2y` y `2y − x`. Las paredes laterales y las caras del cuadro, ventana y reloj comparten pendientes ±½ gracias a `face` de `tools/pixels.mjs`. Esta función inclina columnas, pero deja en manos del dibujante el espesor, el tamaño y el encuentro entre caras.
- El fondo se aplana en y = −160. La puerta de 65 × 95 px y su marco miran al frente. Al abrir, la hoja se comprime horizontalmente. La alfombra usa un rectángulo de pantalla con motivos escalados por 1,65. Las baldosas del umbral son rombos y las de `back_room.gd` son cuadrados de pantalla. El cambio de orientación rompe la continuidad al cruzar.
- La elipse de la mesa redonda (45 × 22 de radios) es razonable. Las patas, los laterales de los muebles y las colisiones de `hall.gd` se trazaron por separado. El desplazamiento de −41 px de los oclusores es coherente con la mano, aunque incluso un mueble bajo puede cortar el haz. Las sombras de contacto son estilizaciones.
- La cámara de Godot traslada una imagen ya proyectada. Desde 0.9.1, [Ground](game/ground.gd) mide el suelo antes de proyectarlo. El arco de ataque sigue la misma proyección que las huellas. Las ocho vistas de los personajes corresponden a direcciones de pantalla, con corrección de la elevación en el exportador.

### Convención aprobada

Una única proyección ortográfica para los puntos de suelo y los vértices elevados. Para u, v en baldosas y z en metros, en píxeles lógicos y con Y hacia abajo,

```text
x = 32 (u − v)
y = 16 (u + v) − 43 cos(30°) z
```

- U avanza (32, 16), V avanza (−32, 16). Una baldosa mide 64 × 32 px y su lado real mide 32√2 / 43 ≈ 1,052 m. Un metro vertical ocupa 37,239 px. Mantener decimales hasta rasterizar.
- Cámara ortográfica a 30° sobre el suelo, bisectriz a 45° de los dos ejes. En el exportador de Blender se mira desde −Y hacia +Y, con Z vertical. En ese sistema U y V corresponden a (32, −32, 0) / 43 y (−32, −32, 0) / 43 metros. Los personajes giran en la escena. Los pivotes de 96 y 160 px siguen en (48, 76) y (80, 108).
- Muros de 2,80 m de alto y 3/16 de baldosa de espesor (≈20 cm). Hoja de 1,25 baldosas por 2,15 m. Tablero a 78 cm, asiento a 49 cm y estantería de 2,12 m. Para orientar muebles usar giros de 90° en planta y proyectar después. Cada cara vertical comparte la base con su huella.
- Ordenar por Y en los pies y en el centro de apoyo de los muebles exentos. La estantería adosada usa su extremo posterior. Los muros del fondo se dibujan detrás y los próximos se recortan conservando colisión y sombra. Evaluar por tramos cualquier pared larga transitable por ambos lados antes de ampliar el mapa.
- El oclusor repite la huella a la altura de la mano (≈1,10 m) solo si el volumen alcanza ese plano. La mesa y las sillas bloquean el paso y dejan pasar el haz. Es una aproximación 2D con una altura de prueba.

### Sala con seguimiento · base artística aprobada

La [variante con seguimiento](tests/calibration/atmosphere.tscn) hereda la proyección y las huellas de la sala neutra. Añade un anexo de 4 × 5 baldosas al otro lado de la puerta izquierda. Las tablas mantienen el mismo origen a ambos lados del umbral. El tabique baja al cruzar el plano medio de la pared con los pies. Mantiene sus colisiones y los oclusores laterales. El carácter abierto del paso y el recorte son específicos de esta prueba local.

La cámara del superviviente conserva el zoom 1× y los 63 px de desplazamiento vertical. Se ampliaron los límites de seguimiento de la prueba. Con **G** se comparan las aristas sobre cuadrícula, las texturas en luz blanca y el contraste de los apliques, la vela y la ventana fría. **H** permite evaluar la ocultación completa desde el anexo. La luz de la ventana en el suelo es una proyección pintada. Las luces ambientales son fijas y la linterna proyecta sombras dinámicas.

Los materiales originales de [tools/calibration.mjs](tools/calibration.mjs) se aplican sobre las caras proyectadas. El empapelado desgastado, las molduras, la veta y el tejido no determinan el tamaño de las huellas. En ventana, Godot conserva el encuadre 16:9 con bandas cuando hace falta. Se midió un cuadrado de 96 px lógicos a 1536 × 864, 1280 × 720, 1024 × 768, 1400 × 600 y 1137 × 711. En todos los casos coincidieron ancho y alto rasterizados. El área útil puede redondearse a píxeles enteros.

## Solución provisional del vestíbulo jugable

La escena usa una base lógica de 768 × 432 y se dibuja a resolución de ventana con vecino más cercano. La cámara sigue la física interpolada, sin redondear a píxeles lógicos ni añadir retardo. Las luces ambientales parpadean de forma leve y la linterna proyecta sombras 2D.

Las paredes laterales y los objetos apoyados en ellas comparten diagonales 2:1. En el generador, `face` desplaza cada columna de píxeles según la pared y mantiene las verticales. Los laterales de los muebles siguen la diagonal opuesta. La puerta y el rellano ajedrezado quedan en el tramo frontal. Alinea muebles, huellas físicas, oclusores y luces al cambiar la orientación.

El escenario provisional se genera con formas, paletas y grano de semilla fija. El superviviente se prerenderiza desde Blender en ocho vistas reales. En reposo y durante la marcha, el superviviente equipado lleva la pistola baja. Al disparar, los brazos absorben el retroceso y el destello nace en la boca del arma. Durante la recarga, la mano libre lleva el cargador hasta la pistola. El daño provoca un sobresalto y el daño letal una caída que termina a ras de suelo. La chaqueta de lona oliva, las botas y la mochila parda se inspiran en el vestuario práctico de la referencia. Las luces de la mansión conservan su papel. El render usa una iluminación base neutra, desgaste por material y reducción a píxeles con transparencia. El pantalón conserva las costuras y bolsillos de la textura, con una silueta más limpia en los muslos. El reposo y el apuntado quieto tienen un apoyo recogido y una flexión leve hacia delante. Desde atrás y en tres cuartos, las rodillas siguen la línea entre caderas y tobillos. La empuñadura se coloca a partir de los dedos de la mano derecha y se mueve con ella.

La cámara ortográfica de producción parte de 30° para encajar con la diagonal 2:1. Las celdas de pie miden 96 × 96 y anclan los pies en (48, 76). Las de caída miden 160 × 160 con el pivote en (80, 108). Las dos conservan el mismo origen y escala en Godot. La silueta en reposo mide entre 65 y 72 píxeles lógicos según la vista y el fotograma. La escala del modelo es única para evitar saltos al girar. La escala, el atuendo y la postura aprobados sirven de base para las animaciones de combate. El proceso de regeneración y las fuentes están en [art-source](art-source/README.md).

La segunda estancia conserva el arte provisional del escenario. El HUD de combate muestra vida y munición en texto. Destellos cálidos señalan disparos y rojos indican impactos o daño.

El superviviente abre la puerta con la mano libre y se inclina al recoger un objeto.

## Civil infectado

El primer infectado lleva camisa azul grisácea con suciedad y una manga desgarrada, pantalón marrón lavado y zapatos civiles raspados. La nuca caída, un hombro más bajo, la piel pálida moteada y un paso arrastrado distinguen su silueta de la chaqueta oliva y la mochila del superviviente. Las proporciones siguen siendo humanas. Sus codos y rodillas se flexionan por el peso del cuerpo, y la inclinación le hace parecer más bajo en parte de las vistas.

Para anunciar el golpe, baja el centro de gravedad, gira el torso y levanta el brazo derecho. El ataque barre hacia delante. Durante la recuperación, el brazo cae y el cuerpo tarda en recomponerse. El arco ámbar de preparación y el arco rojo de ejecución son una ayuda aparte que puede ocultarse desde Opciones. La luz base y los píxeles transparentes siguen el mismo flujo de Blender que el superviviente.

## Incapacitación y rescate

El superviviente cae sobre una rodilla y baja la cabeza. El compañero se agacha y extiende las manos para asistirlo. La recuperación invierte el gesto de caída para ponerse de pie. Si vence su tiempo, el personaje pierde el apoyo y queda tendido. Todas las poses se ven en ocho direcciones y conservan el pivote del actor.

La barra ámbar aparece durante el rescate en ambas vistas. El texto bajo la escena indica a quién le queda tiempo. La derrota oscurece el vestíbulo y deja las opciones de salida a la vista.

## Interfaz del encuentro

La cuadrícula de inventario se muestra sobre la partida atenuada. Fondo madera oscura, borde de latón y siluetas de objeto originales con píxeles grandes. Los iconos giran y escalan con la huella de cada objeto. El verde marca una colocación válida y el granate una inválida. El arma equipada lleva una etiqueta y los objetos del escenario se señalan con un anillo a ras de suelo.

## Primer sector modular · 0.10.0

El vestíbulo combina tarima, alfombra granate y un tramo de escalera con desembarco en sombra. El pasillo cambia a losa fría. En la biblioteca se concentran la madera y los libros bajo una ventana azul. El servicio reúne cajas de madera junto a una única luz cálida. El rellano alto recupera la tarima y deja más espacio a la penumbra.

Los paños usan el empapelado, las molduras y la veta del estudio de ambiente. La fachada que taparía al jugador local se recorta a un zócalo bajo. El contorno de colisión y el oclusor a altura de la mano siguen activos. Los suelos, marcos, peldaños y muebles usan la misma proyección de `Ground`.

[Vista general del sector](devlog/mansion-sector.webp) · [Vestíbulo](devlog/mansion-vestibulo.webp) · [Rellano alto](devlog/mansion-rellano.webp)

## Escalera y rellano · 0.10.2

El rellano nace en la cota del último peldaño y queda sobre el fondo del vestíbulo, separado de las estanterías de la biblioteca. Los laterales de la escalera son abiertos. Los peldaños y los tramos de barandilla se ordenan con los actores por su huella en planta. El lado próximo puede tapar parte de las piernas cuando corresponde. La cámara asciende de forma continua mientras los pies cambian de cota cerca del borde de cada peldaño.

Las estancias conservan el dibujo completo y los recortes de fachada de la primera versión modular. La ocultación a través de vanos se retiró tras la prueba de 0.10.1.

## Fundido por estancias · aprobado en 0.10.3

Cada suelo, mueble y luz se funde con su estancia. Los muros compartidos y los marcos conservan su tramo completo cuando dan a un interior visible. Los peldaños y las barandillas conservan su orden en planta. Durante el tránsito se ven ambos desembarcos. El dibujo de las piezas mantiene sus nodos y sus oclusores en el sitio original.

## Primera serie de mobiliario · 0.10.4

El reloj de pie tiene caja de nogal, esfera de esmalte y péndulo de latón. La butaca usa cuero granate con capitoné hundido, brazos enrollados y una costura abierta. La cómoda de roble combina cajones rebajados, tiradores caídos y marcas en el barniz. En la estantería de nogal alternan libros de alturas distintas, huecos, una pila horizontal y armarios en la base. El contraste entre la veta, los cantos y las juntas se decide en material y geometría. Los apliques y la linterna del juego iluminan los sprites sobre esa base.

Las cuatro piezas y el [método de producción](art-source/README.md#producción-de-mobiliario) están aprobados. El método conserva la cámara, la proyección vertical y la escala del superviviente. Queda para más adelante un ajuste ligero de contraste y nitidez.

## Mandos del suministro · 0.11.0

Los mandos son cajas metálicas murales dibujadas a la escala de `Ground`. Los pilotos indican circuito abierto, contacto en ámbar y suministro en verde. El interruptor cambia de posición al accionarse. Los dos mandos se funden con su estancia. La puerta de servicio reutiliza la hoja y el marco existentes con refuerzos y un piloto propio.

## Cómo evaluar la siguiente pasada

En cooperativo, el triángulo sobre el personaje local y el indicador de conexión comparten color. J1 usa ámbar y J2 azul claro. La ropa y el haz de J2 tienen un matiz frío provisional para distinguirlo a distancia.

Comparar la misma posición con la linterna encendida y apagada. Revisar la lectura de la puerta, las sombras tras los sillones y la separación del abrigo sobre la madera. Al caminar alrededor de la mesa, los pies deben cambiar de profundidad sin que desaparezca el personaje entero.
