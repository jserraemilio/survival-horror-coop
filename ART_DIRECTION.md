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

## Solución provisional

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

## Cómo evaluar la siguiente pasada

En cooperativo, el triángulo sobre el personaje local y el indicador de conexión comparten color. J1 usa ámbar y J2 azul claro. La ropa y el haz de J2 tienen un matiz frío provisional para distinguirlo a distancia.

Comparar la misma posición con la linterna encendida y apagada. Revisar la lectura de la puerta, las sombras tras los sillones y la separación del abrigo sobre la madera. Al caminar alrededor de la mesa, los pies deben cambiar de profundidad sin que desaparezca el personaje entero.
