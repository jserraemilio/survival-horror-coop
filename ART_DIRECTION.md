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

Los dibujos se generan fuera del juego con formas, paletas y grano de semilla fija. El superviviente usa cuatro fotogramas por vista y refleja el perfil. El objetivo posterior es mejorar anatomía, transiciones de pose, materiales y deterioro. La escalera, el HUD y las criaturas quedan pendientes de diseño.

La segunda estancia y la criatura usan formas y colores deliberadamente provisionales. El HUD de combate muestra vida y munición en texto. Destellos cálidos señalan disparos y rojos indican impactos o daño.

El disparo desplaza brevemente el cuerpo del superviviente. La criatura levanta los brazos y dibuja un arco ámbar a ras de suelo antes de golpear. La postura y el color del arco cambian durante el golpe y la recuperación se reconoce por la postura encorvada.

La cuadrícula de inventario se muestra sobre la partida atenuada. Fondo madera oscura, borde de latón y siluetas de objeto originales con píxeles grandes. Los iconos giran y escalan con la huella de cada objeto. El verde marca una colocación válida y el granate una inválida. El arma equipada lleva una etiqueta y los objetos del escenario se señalan con un anillo a ras de suelo.

## Cómo evaluar la siguiente pasada

En cooperativo, el triángulo sobre el personaje local y el indicador de conexión comparten color. J1 usa ámbar y J2 azul claro. La ropa y el haz de J2 tienen un matiz frío provisional para distinguirlo a distancia.

Comparar la misma posición con la linterna encendida y apagada. Revisar la lectura de la puerta, las sombras tras los sillones y la separación del abrigo sobre la madera. Al caminar alrededor de la mesa, los pies deben cambiar de profundidad sin que desaparezca el personaje entero.
