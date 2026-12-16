# Piloto local de Godot MCP

El piloto usa [shin2344234/godot-mcp v0.1.2](https://github.com/shin2344234/godot-mcp/releases/tag/v0.1.2), commit `7116e47`, con Node y el Godot 4.8 estándar ya instalados. Su validación inicial se hizo con el juego en `74cc3be`. El paquete y el lock de npm están en `.godot/mcp-pilot/server/` y la copia del proyecto está en `.godot/mcp-pilot/project/`. El addon y los datos de usuario de Godot del piloto quedan dentro de esa carpeta. La instalación no forma parte del juego ni de sus exportaciones.

## Cuándo usarlo

Usa `godot_pilot` en Codex para leer un nodo o una propiedad del juego en marcha, reproducir una secuencia corta de entradas, investigar un error o capturar una vista. Para editar código, ejecutar la batería completa y generar el DevLog, usa el flujo habitual. Las pruebas nativas siguen comprobando casos como el daño autoritativo, la deduplicación del disparo y la reconexión. El MCP permite inspeccionar qué ocurrió en una partida concreta.

`codex mcp get godot_pilot` muestra la configuración desde una terminal local. Si el catálogo de una sesión anterior no lo muestra, abre una sesión nueva de Codex en el proyecto. El servidor usa stdio y una lista de herramientas de inspección y control. Los puertos efímeros de depuración y el UDP 27948 de la prueba ENet usan `127.0.0.1`.

## Ejecutar el piloto

- Usa `godot_run_start` con `headless: true` para inspección sin ventana. Para un par ENet, inicia `res://pilot_host.tscn` y luego `res://pilot_guest.tscn`. Pasa el `run_id` correspondiente en cada acción, lectura y captura, y cierra ambos con `godot_run_stop`.
- El lanzador fuerza el modo proceso. `godot_run_start` en v0.1.2 carece de argumentos de juego, por lo que las dos escenas de prueba seleccionan el rol en la copia aislada. El código de producción sigue usando sus argumentos habituales.
- Consulta `.\toggle-preview.bat --status` antes de abrir gráficos. En HEADLESS el lanzador rechaza el arranque gráfico ordinario. Después de la autorización expresa para una prueba temporal, usa `node .godot/mcp-pilot/probe.mjs --graphical`. La autorización se limita a ese proceso y el script cierra sus ventanas. En PREVIEW se permite iniciar procesos con `headless: false`.
- Para repetir la comprobación sin ventana, ejecuta `node .godot/mcp-pilot/probe.mjs`. Para refrescar la copia desde el commit actual, detén primero sus procesos y ejecuta `node .godot/mcp-pilot/refresh.mjs`. La copia usa archivos confirmados en Git.

Se verificaron teclado, ratón, movimiento replicado y disparos, lectura de nodos y variables, un punto de interrupción, dos capturas reales y el cierre de ambos procesos en Windows. Las pruebas existentes también pasaron en el proyecto principal. Las capturas son de ejecuciones locales de prueba y se guardan en la carpeta del piloto.

## Desactivar o quitar

En `.codex/config.toml`, cambia `enabled` a `false` en la sección `[mcp_servers.godot_pilot]` y abre una sesión nueva. Para quitarlo, detén las instancias del piloto, elimina solo esa sección y borra la carpeta local `.godot/mcp-pilot/`. Conserva las demás secciones de Codex y la caché Godot del juego.
