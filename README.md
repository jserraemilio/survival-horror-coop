# Survival Horror Coop

Prototipo local de exploración isométrica en una mansión. Empieza en el vestíbulo, sigue el rastro hasta la puerta del fondo y cruza al rellano. Puedes volver a cerrarla cuando tus pies hayan despejado el umbral.

## Jugar en Windows

Se usa [Godot 4.8 estable estándar para Windows x64](https://godotengine.org/download/archive/4.8-stable/). En este ordenador está extraído en el perfil del usuario. Desde PowerShell en la raíz del proyecto ejecuta lo siguiente.

```powershell
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
& $godot --version
& $godot --path . --headless --import
& $godot --path .
```

La importación se necesita en la primera ejecución de una copia nueva o tras regenerar gráficos. También se puede abrir `project.godot` con el editor y pulsar **F5**. Para abrir el editor desde la misma terminal usa `& $godot --editor --path .`. En otros equipos ajusta la ruta al ejecutable.

| Control | Acción |
| --- | --- |
| W, A, S, D | Caminar según los ejes de pantalla. Combina dos para ir en diagonal. |
| Ratón | Orientar al personaje y apuntar la linterna. |
| F | Apagar o encender el haz. |
| E | Abrir o cerrar cuando aparezca el aviso. |
| Alt + F4 | Salir de la ventana del juego. |

El ángulo de cámara es fijo. La cámara sigue al personaje y se detiene cerca de los bordes. El prototipo se ejecuta en local para una persona.

## Verificar cambios

En la misma terminal, tras importar los recursos, ejecuta la prueba sin ventana. El resultado esperado es `Fallos: 0` y código de salida 0.

```powershell
& $godot --path . --headless --fixed-fps 60 --script res://tests/check.gd
```

La variante gráfica también mide la luz tras un sillón y guarda dos capturas en `.godot/start.png` y `.godot/landing.png`. Abre su propia ventana y termina automáticamente.

```powershell
& $godot --path . --fixed-fps 60 --script res://tests/check.gd -- --capture
```

## Dónde cambiar cada cosa

- [game/hall.tscn](game/hall.tscn) define el espacio, la iluminación ambiente y el aviso. [game/hall.gd](game/hall.gd) coloca los cuerpos, crea las luces y añade el jugador al iniciar.
- [game/player.gd](game/player.gd) gestiona movimiento y orientación. [game/door.gd](game/door.gd) controla la puerta.
- `art/` contiene los PNG listos para usar. Para redibujarlos de forma opcional, ejecuta `node tools/draw.mjs` desde la raíz con Node 24 y repite la importación. Se sobrescriben los gráficos provisionales. No requiere paquetes npm.
- [Diseño](GAME_DESIGN.md), [dirección artística](ART_DIRECTION.md), [hoja de ruta](ROADMAP.md) y [guía de trabajo](AGENTS.md).
