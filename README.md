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
| Botón derecho del ratón | Mantener para apuntar y caminar más despacio. |
| Botón izquierdo | Disparar mientras se apunta. |
| R | Recargar con munición de reserva. |
| Escape | Abrir o cerrar las opciones durante la partida. |
| Alt + F4 | Salir de la ventana del juego. |

El menú inicial permite jugar, ajustar el volumen y silenciarlo. El volumen comienza al 50 % cada vez que se inicia el juego. En cooperativo, cada ventana tiene sus propios controles de sonido y Escape no pausa la partida compartida.

Para repetir la prueba, pulsa **Escape → Reiniciar encuentro**. Los personajes vuelven al inicio con su vida, munición y linterna restauradas, la criatura reaparece y la puerta se cierra. En cooperativo, el anfitrión reinicia el encuentro para ambos con la conexión activa. Se conservan el volumen y el silencio de cada ventana.

La linterna y la pose siguen al cursor. Si el cursor está sobre la criatura, el disparo comprueba su posición en el suelo. La puerta y los muebles siguen bloqueando la trayectoria. El retroceso se ve en el personaje y el impacto confirmado tiene su propio destello y sonido. El invitado recibe el efecto del disparo de inmediato cuando su último estado indica que puede disparar. El anfitrión confirma la munición y el daño.

La criatura puede rodear muebles y pasar por la puerta abierta. Cuando levanta los brazos y aparece un arco ámbar, puedes salir de la trayectoria caminando. Mientras se recupera, puedes ganar distancia o recargar. El HUD y los sonidos distinguen la recarga, el cargador vacío y la falta de reserva. Al llegar a cero de vida el personaje queda inmóvil.

Los tiempos, el alcance, el desplazamiento del ataque y la reacción al disparo se pueden ajustar en [enemy.tscn](game/enemy.tscn). Los ajustes de pistola están en el nodo Combat de [player.tscn](game/player.tscn). El balance y los efectos siguen siendo provisionales.

La cámara sigue al personaje local y se detiene cerca de los bordes.

## Cooperativo para dos

Haz doble clic en `play-coop.bat`. El anfitrión (J1, ámbar) aparece a la izquierda y el invitado (J2, azul) a la derecha. Espera a que ambas ventanas indiquen **2/2 · Conectados**. Haz clic en una ventana para controlarla o alterna con Alt + Tab. El triángulo marca a tu personaje. Con un teclado y un ratón se juega por turnos de control.

Prueba a apagar una linterna y a abrir la puerta desde una ventana. Cruza con el otro personaje y observa qué pasa si intentas cerrar con alguien en el umbral. Puedes cerrar las ventanas por separado. El anfitrión puede seguir jugando si sale J2. Para volver a añadir al invitado local ejecuta `.\play.bat -- --local-client`. Si se pierde el anfitrión, el invitado puede pulsar **R** cuando el anfitrión vuelva a estar disponible.

La pareja local usa solo `127.0.0.1`. Para probar entre dos equipos de una red de confianza, usa la misma versión en ambos y ejecuta estos comandos por separado desde la raíz. Sustituye la IP de ejemplo por la del anfitrión.

```powershell
# En el primer equipo
.\play.bat -- --host
# En el segundo equipo
.\play.bat -- --join=192.168.1.25
```

ENet usa UDP 27841. Puedes añadir `--port=27900` después del rol en ambos equipos. El modo `--host` escucha en las interfaces de red y admite un invitado sin autenticación. No hay servidor de encuentro, retransmisión ni gestión de NAT. Hasta ahora solo se ha validado en un ordenador.

## Verificar cambios

En la misma terminal, tras importar los recursos, ejecuta la prueba sin ventana. El resultado esperado es `Fallos: 0` y código de salida 0.

```powershell
& $godot --path . --headless --fixed-fps 60 --script res://tests/check.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/combat.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/aim.gd
& $godot --path . --headless --script res://tests/menu.gd
& $godot --path . --headless --script res://tests/network_combat.gd -- --local-host --port=27932
# Dos procesos ENet. El anfitrión inicia y verifica dos conexiones sucesivas.
& $godot --path . --headless --script res://tests/coop.gd -- --local-host --port=27931
```

Para verificar la cámara, repite el recorrido a frecuencias de render diferentes de la física del juego.

```powershell
foreach ($fps in 60,120,144) { & $godot --path . --headless --fixed-fps $fps --script res://tests/camera.gd }
```

Las siguientes pruebas gráficas requieren autorización para ejecución automática en HEADLESS. La primera mide la luz tras un sillón y guarda capturas en `.godot/start.png` y `.godot/landing.png`. La segunda comprueba el movimiento de una marca fija en pantalla con la ventana inicial a escala 2×. Ambas terminan solas.

```powershell
& $godot --path . --fixed-fps 60 --script res://tests/check.gd -- --capture
& $godot --path . --fixed-fps 144 --script res://tests/camera.gd -- --pixels
& $godot --path . --script res://tests/coop.gd -- --local-host --port=27931 --capture
```

## Diario

Añade los hitos al final de [entries.json](devlog/entries.json). Una captura opcional lleva `image` y `alt`. Ejecuta `node tools/devlog.mjs` para generar la página estática y [CHANGELOG.md](CHANGELOG.md). Con `--check` comprueba si están al día. No hace falta servidor ni instalar paquetes.

## Dónde cambiar cada cosa

- [game/hall.tscn](game/hall.tscn) define el espacio, la iluminación ambiente y el aviso. [game/hall.gd](game/hall.gd) coloca los cuerpos, crea las luces y añade el jugador al iniciar.
- [game/player.gd](game/player.gd) gestiona movimiento y orientación. [game/door.gd](game/door.gd) controla la puerta.
- [game/session.gd](game/session.gd) gestiona las conexiones, los controles de cada jugador y las actualizaciones de estado del anfitrión.
- `art/` contiene los PNG listos para usar. Para redibujarlos de forma opcional, ejecuta `node tools/draw.mjs` desde la raíz con Node 24 y repite la importación. Se sobrescriben los gráficos provisionales. No requiere paquetes npm.
- [Diseño](GAME_DESIGN.md), [dirección artística](ART_DIRECTION.md), [hoja de ruta](ROADMAP.md) y [guía de trabajo](AGENTS.md).
