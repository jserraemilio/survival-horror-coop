# Survival Horror Coop

Prototipo local de exploración isométrica en una mansión. Empieza en el vestíbulo, sigue el rastro hasta la puerta del fondo y cruza al rellano. Puedes volver a cerrarla cuando tus pies hayan despejado el umbral.

## Jugar en Windows

Haz doble clic en `play.bat` para jugar o en `open-editor.bat` para editar. Funcionan en ambos modos. Abre `open-devlog.bat` para ver el [diario local](devlog/index.html) con capturas.

`toggle-preview.bat` alterna entre **HEADLESS** (predeterminado, se pide permiso antes de pruebas gráficas automáticas) y **PREVIEW** (permite pruebas gráficas y abre los hitos jugables). Consulta sin cambiar con `.\toggle-preview.bat --status`. El valor se guarda en `.preview-mode`, fuera de Git. La preferencia guía el trabajo de los agentes.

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

Para verificar la cámara, repite el recorrido a frecuencias de render diferentes de la física del juego.

```powershell
foreach ($fps in 60,120,144) { & $godot --path . --headless --fixed-fps $fps --script res://tests/camera.gd }
```

Las siguientes pruebas gráficas requieren autorización para ejecución automática en HEADLESS. La primera mide la luz tras un sillón y guarda capturas en `.godot/start.png` y `.godot/landing.png`. La segunda comprueba el movimiento de una marca fija en pantalla con la ventana inicial a escala 2×. Ambas terminan solas.

```powershell
& $godot --path . --fixed-fps 60 --script res://tests/check.gd -- --capture
& $godot --path . --fixed-fps 144 --script res://tests/camera.gd -- --pixels
```

## Diario

Añade los hitos al final de [entries.json](devlog/entries.json). Una captura opcional lleva `image` y `alt`. Ejecuta `node tools/devlog.mjs` para generar la página estática y [CHANGELOG.md](CHANGELOG.md). Con `--check` comprueba si están al día. No hace falta servidor ni instalar paquetes.

## Dónde cambiar cada cosa

- [game/hall.tscn](game/hall.tscn) define el espacio, la iluminación ambiente y el aviso. [game/hall.gd](game/hall.gd) coloca los cuerpos, crea las luces y añade el jugador al iniciar.
- [game/player.gd](game/player.gd) gestiona movimiento y orientación. [game/door.gd](game/door.gd) controla la puerta.
- `art/` contiene los PNG listos para usar. Para redibujarlos de forma opcional, ejecuta `node tools/draw.mjs` desde la raíz con Node 24 y repite la importación. Se sobrescriben los gráficos provisionales. No requiere paquetes npm.
- [Diseño](GAME_DESIGN.md), [dirección artística](ART_DIRECTION.md), [hoja de ruta](ROADMAP.md) y [guía de trabajo](AGENTS.md).
