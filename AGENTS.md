# Guía de trabajo

Proyecto personal de aprendizaje. Hablamos en español. Quien desarrolla conoce programación web y está aprendiendo Godot. Explica las decisiones del motor que afecten a la siguiente iteración y ejecuta los cambios y las pruebas que estén a tu alcance.

## Antes de cambiar el juego

1. Revisa el estado de Git, [el diseño](GAME_DESIGN.md) y [la hoja de ruta](ROADMAP.md). Conserva los cambios ajenos.
2. Para arte o cámara, consulta [la dirección artística](ART_DIRECTION.md) y abre `references/concept.png`. Es material de referencia y queda fuera de las importaciones del juego.
3. Mantén Godot 4 estándar, GDScript y el mundo 2D con proyección isométrica fija. Prioriza soluciones nativas y pequeñas. La red prevista es ENet para dos personas.
4. Limita la iteración al objetivo acordado. El bucle definitivo sigue abierto. Combate, inventario, enemigos, progresión y generación procedural quedan fuera del prototipo inicial.

## Convenciones prácticas

- El origen de cada actor son sus pies. Añade cuerpos que compartan profundidad bajo `Hall/Objects` y comprueba su orden visual desde ambos lados.
- El contorno de colisión se dibuja en el suelo. El oclusor de la linterna corresponde aproximadamente a la altura de la mano. Revisa ambos al mover muebles o puertas.
- Solo el jugador local lee el teclado y el ratón y activa su cámara. Separa la intención del jugador del estado de los objetos compartidos.
- Versiona los PNG, sus archivos `.import` y los `.uid` de los scripts. Los PNG provisionales proceden de `tools/draw.mjs`. Regenerarlos sobrescribe esos ficheros. Conserva cualquier arte manual en archivos distintos.
- Evita dependencias nuevas salvo que resuelvan una necesidad concreta. El juego y sus pruebas solo requieren Godot.

## Al terminar

Ejecuta la importación y la prueba de [README](README.md). Si cambia la presentación, ejecuta también la validación gráfica y revisa las capturas. Comprueba los errores en consola aunque el proceso devuelva éxito. Documenta qué se probó y qué falta.

Actualiza ROADMAP con lo que funciona y el siguiente paso. Ajusta README para cambios de ejecución o controles, GAME_DESIGN para decisiones de juego, ART_DIRECTION para cambios visuales y esta guía si cambian las convenciones. Distingue lo que ya se puede jugar, los objetivos aprobados y las hipótesis pendientes.
