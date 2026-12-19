# Guía de trabajo

Proyecto personal de aprendizaje. Hablamos en español. Quien desarrolla conoce programación web y está aprendiendo Godot. Explica las decisiones del motor que afecten a la siguiente iteración y ejecuta los cambios y las pruebas que estén a tu alcance.

## Antes de cambiar el juego

1. Revisa el estado de Git, [el diseño](GAME_DESIGN.md) y [la hoja de ruta](ROADMAP.md). Conserva los cambios ajenos.
2. Para arte o cámara, consulta [la dirección artística](ART_DIRECTION.md) y abre `references/concept.png`. Es material de referencia y queda fuera de las importaciones del juego.
3. Mantén Godot 4 estándar, GDScript y el mundo 2D con proyección isométrica fija. Prioriza soluciones nativas y pequeñas. La red prevista es ENet para dos personas.
4. Limita la iteración al objetivo acordado. El bucle definitivo sigue abierto. Combate, inventario, enemigos, progresión y generación procedural quedan fuera del prototipo inicial.

## Convenciones prácticas

- El origen de cada actor son sus pies. Añade cuerpos que compartan profundidad bajo `Hall/Objects` y comprueba su orden visual desde ambos lados.
- Usa `Ground` para proyectar la planta y medir distancias físicas entre pies. Conserva los nodos y los mensajes ENet en coordenadas proyectadas.
- El contorno de colisión se dibuja en el suelo. El oclusor de la linterna corresponde aproximadamente a la altura de la mano. Revisa ambos al mover muebles o puertas.
- Solo el jugador local lee el teclado y el ratón y activa su cámara. Separa la intención del jugador del estado de los objetos compartidos.
- El inventario y los objetos del suelo cambian en el anfitrión. Mantén la reserva en las pilas y los cartuchos cargados en la instancia de la pistola. La interfaz previsualiza el arrastre y solicita operaciones sobre la revisión actual del inventario.
- Versiona los PNG, sus archivos `.import` y los `.uid` de los scripts. Los PNG provisionales proceden de `tools/draw.mjs`. Regenerarlos sobrescribe esos ficheros. Conserva cualquier arte manual en archivos distintos.
- Las fuentes Blender y sus referencias viven en `art-source/`. Exporta el superviviente mediante `tools/art/render.ps1` y mantén el pivote de los pies al generar el atlas. Las poses representan estados del juego y las operaciones siguen en el anfitrión. Reutiliza la confirmación de disparo para evitar que el invitado lo vea dos veces.
- Evita dependencias nuevas salvo que resuelvan una necesidad concreta. El juego y sus pruebas solo requieren Godot.

## Modo de trabajo local

La calidad y la fiabilidad tienen prioridad. Antes de cada ejecución gráfica automática consulta `.\toggle-preview.bat --status`. Lee `.preview-mode` en la raíz, excluido de Git. Si falta o el valor no es válido, usa HEADLESS. Solo el usuario decide cambiar la preferencia permanente. Los lanzadores manuales siempre funcionan.

- **HEADLESS** por defecto. Trabaja en segundo plano y usa pruebas sin interfaz cuando basten. Si necesitas gráficos, explica por qué, qué comprobarás y el tiempo aproximado. Pide permiso una vez por tarea antes de abrir ventanas. La autorización cubre sus pruebas y correcciones relacionadas. Al acabar vuelve al flujo sin ventanas y conserva la preferencia. Si se rechaza, continúa lo posible y registra lo pendiente. Si limita la calidad, avisa y recomienda PREVIEW temporal o permanente.
- **PREVIEW** permite pruebas gráficas según necesidad sin pedir permiso en cada ejecución. Al final de un hito jugable significativo abre la versión nueva para que el usuario la pruebe.
- En ambos modos cierra solo las instancias de prueba que hayas abierto. Usa cierres automáticos o identifica tus procesos. Nunca cierres ni reinicies los del usuario sin permiso.

El [piloto de Godot MCP](MCP_GODOT.md) se retiró. Usa las herramientas y pruebas nativas. Antes de instalar cualquier MCP de Godot, revisa su procedencia y pide confirmación del repositorio y la versión exacta.

## Al terminar un hito

1. Valida el funcionamiento según [README](README.md). Lee los errores de consola incluso si el proceso termina con éxito. Determina si hacen falta pruebas gráficas y aplica el modo local. Corrige y repite lo necesario. Un éxito headless no valida la imagen.
2. Aprovecha pruebas autorizadas para guardar capturas reales si aportan valor. En PREVIEW captura cambios visuales significativos. Si solo buscas evidencia en HEADLESS pide autorización previa, salvo petición expresa del usuario. Acepta peticiones de evidencia en ambos modos. No presentes arte conceptual o de IA como captura. Reserva GIF o vídeo breve para movimiento que una imagen no explique. Evita vídeos pesados en Git, capturas de cambios internos y análisis de imágenes sin utilidad.
3. Cierra las pruebas. Agrupa cambios significativos en una entrada de unas 30–80 palabras al final de `devlog/entries.json`, única fuente del diario. Incluye fecha, versión, título, estado, resumen, decisiones justificadas, validaciones y limitaciones. La evidencia es opcional. Ejecuta `node tools/devlog.mjs` y verifica con `node tools/devlog.mjs --check`. No edites a mano el HTML ni CHANGELOG.md.
4. Actualiza ROADMAP y los documentos afectados. Revisa el diff, añade solo los archivos de la tarea y crea un commit local después de cada hito significativo validado. Sube el commit al repositorio remoto con push tras verificar las pruebas pertinentes. Nunca publiques cambios incompletos ni con pruebas fallidas. Si falla el push, conserva el commit y comunica el bloqueo. Comprueba el modo antes de dejar el juego abierto en PREVIEW. Resume qué cambió y qué probar, separando validación automática, inspección visual y pruebas manuales pendientes.

Automatiza lo repetitivo y dirige las pruebas al cambio sin sacrificar cobertura. Evita sondeos continuos, procesos o dependencias innecesarias y documentación redundante. Si un resumen extenso justifica delegar y hay modelos independientes disponibles, usa uno ligero de razonamiento bajo. Evita agentes persistentes y llamadas sin valor. El diario no debe bloquear el desarrollo.

Ajusta README para ejecución y controles, GAME_DESIGN para decisiones de juego, ART_DIRECTION para cambios visuales y esta guía para convenciones. Distingue lo jugable, los objetivos aprobados y las hipótesis pendientes.
