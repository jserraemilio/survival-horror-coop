# Survival Horror Coop

Prototipo de survival horror isométrico para una o dos personas. En la v0.11.0, explora el primer sector de la mansión y restablece la corriente de la puerta de seguridad.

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

La importación se necesita en la primera ejecución de una copia nueva o tras regenerar gráficos. El lanzador importa los atlas si falta su caché inicial. También se puede abrir `project.godot` con el editor y pulsar **F5**. Para abrir el editor desde la misma terminal usa `& $godot --editor --path .`. En otros equipos ajusta la ruta al ejecutable.

| Control | Acción |
| --- | --- |
| W, A, S, D | Caminar según los ejes de pantalla. Combina dos para ir en diagonal. |
| Ratón | Orientar al personaje y apuntar la linterna. |
| F | Apagar o encender el haz. |
| E | Recoger y usar puertas y mandos. Mantén para reanimar o sujetar la palanca de servicio en cooperativo. |
| Botón derecho del ratón | Mantener para apuntar y caminar más despacio. |
| Botón izquierdo | Disparar mientras se apunta. |
| R | Recargar con munición del inventario. Si estás arrastrando un objeto, lo gira. |
| I | Abrir o cerrar el inventario. |
| Arrastrar en el inventario | Mover un objeto o combinarlo con una pila compatible. |
| Clic derecho en un objeto | Abrir sus acciones. |
| Escape | Cancelar el arrastre, cerrar el inventario o abrir y cerrar las opciones. |
| Alt + F4 | Salir de la ventana del juego. |

El menú inicial permite jugar, ajustar el volumen y silenciarlo. El volumen comienza al 50 % cada vez que se inicia el juego. En cooperativo, cada ventana tiene sus propios controles de sonido y Escape no pausa la partida compartida.

En la mansión, el fundido por estancias empieza activado. **Escape → Visibilidad por estancias** permite desactivarlo en esa ventana durante el desarrollo. Cruza el vano del vestíbulo y vuelve sobre tus pasos para comparar ambas vistas. En la escalera se revelan ambos desembarcos durante el tránsito.

Para repetir la prueba, pulsa **Escape → Reiniciar encuentro**. Se restauran los personajes, sus inventarios, los objetos del suelo, la criatura y el circuito eléctrico. Las puertas vuelven a su estado inicial y ambos jugadores regresan al vestíbulo. En cooperativo, el anfitrión reinicia el encuentro para ambos con la conexión activa.

En cooperativo, acércate a un compañero incapacitado y mantén **E** durante 3 s. El plazo inicial es 40 s. Soltar la tecla, moverte o recibir un golpe cancela la acción. La reanimación devuelve un 25 % de vida. En caso de derrota, puedes volver al menú o reiniciar desde la ventana del anfitrión. Los ajustes del rescate están en **Hall → Session → Survival** en Godot.

Para valorar la animación del infectado, desactiva **Indicador de ataque** en Escape y acércate hasta que levante un brazo. Puedes apartarte con WASD. El ajuste es local a la ventana y el sonido de aviso sigue activo.

La linterna y la pose siguen al cursor. Si el cursor está sobre la criatura, el disparo comprueba su posición en el suelo. La puerta y los muebles siguen bloqueando la trayectoria. El retroceso se ve en el personaje y el impacto confirmado tiene su propio destello y sonido. El invitado recibe el efecto del disparo de inmediato cuando su último estado indica que puede disparar. El anfitrión confirma la munición y el daño.

Con la pistola equipada, el superviviente la lleva baja al caminar. Mantén el botón derecho para levantarla. Durante la recarga puedes seguir moviéndote. Al sufrir daño, la reacción se superpone brevemente a otras poses. Si caes, puedes repetir la prueba desde el menú de opciones del anfitrión.

La criatura puede rodear muebles y pasar por las puertas abiertas de la planta baja. Cuando levanta los brazos y aparece un arco ámbar, puedes salir de la trayectoria caminando. Mientras se recupera, puedes ganar distancia o recargar. El HUD y los sonidos distinguen la recarga, el cargador vacío y la falta de reserva. Al llegar a cero de vida el personaje queda inmóvil.

Los tiempos, el alcance, el desplazamiento del ataque y la reacción al disparo se pueden ajustar en [enemy.tscn](game/enemy.tscn). Los ajustes de pistola están en el nodo Combat de [player.tscn](game/player.tscn). El balance y los efectos siguen siendo provisionales.

Sube y baja la escalera del vestíbulo con **WASD**, siguiendo la diagonal de los peldaños. Puedes parar o dar la vuelta en el tramo. Quién ocupa un escalón o un desembarco influye en el paso de su compañero. La cámara acompaña la marcha con las dos plantas visibles desde los peldaños.

## Restablecer la energía

Recoge y examina la nota de mantenimiento del vestíbulo. Tras encontrar el fusible de la biblioteca, pulsa **E** junto al cuadro de servicio para instalarlo.

- **En pareja.** Una persona mantiene **E** en el cuadro y la otra pulsa **E** en el interruptor del rellano cuando su piloto esté ámbar. Soltar la tecla, moverse o sufrir un golpe abre el contacto. Tras un golpe, suelta **E** para volver a sujetar la palanca. Para jugar esta secuencia con controles simultáneos, usa dos equipos. Alternar el foco entre ventanas suelta la palanca.
- **Sin invitado.** Tras instalar el fusible, vuelve a pulsar **E** para activar un puente de 30 segundos. Sube al rellano y acciona el interruptor antes de que caduque. Si se agota el tiempo, puedes volver a activar el puente.

El piloto verde y el relé confirman que vuelve la corriente. Regresa al cuarto de servicio para abrir la puerta de seguridad y recoger el botiquín.

## Inventario y recursos

Cada personaje empieza con una pistola equipada y su reserva de cartuchos en una cuadrícula de 6 × 4. En el vestíbulo hay munición, un botiquín junto al sillón izquierdo, una nota y una llave hacia el fondo de la alfombra. Pulsa **E** cuando aparezca el aviso. Si solo cabe una parte de una pila, el resto queda en el suelo. La llave se consume al desbloquear el acceso al pasillo.

Abre el inventario con **I**. Arrastra para recolocar, pulsa **R** durante el arrastre para girar y suelta sobre una pila compatible para combinar. Las posiciones válidas se marcan en verde y las inválidas en rojo. Clic derecho permite equipar, examinar, dividir una cantidad, usar un botiquín si tienes heridas o soltar un objeto. Para compartir parte de una pila, sepárala primero y suelta la nueva. La pistola conserva los cartuchos cargados al soltarla.

Mientras el inventario está abierto, la partida sigue y la criatura puede acercarse. Los controles del personaje se bloquean durante ese tiempo. Puedes cambiar la tecla en **Proyecto → Ajustes del proyecto → Mapa de entrada → inventory**. El tamaño de la cuadrícula y la cura se ajustan en el nodo Combat de [player.tscn](game/player.tscn). Los tamaños, iconos y límites de pila se editan en [los recursos de objeto](game/inventory/items).

## Cooperativo para dos

Haz doble clic en `play-coop.bat`. El anfitrión (J1, ámbar) aparece a la izquierda y el invitado (J2, azul) a la derecha. Espera a que ambas ventanas indiquen **2/2 · Conectados**. Haz clic en una ventana para controlarla o alterna con Alt + Tab. El triángulo marca a tu personaje. Con un teclado y un ratón se juega por turnos de control.

Deja a J1 en el vestíbulo mientras J2 sube con WASD. Desde J1 se ve el ascenso. En el rellano, suelta la pistola con J2. Sube con J1, recógela y comprueba su cargador. Puedes cerrar las ventanas por separado. El anfitrión conserva en memoria el inventario y la vida de J2 hasta el reinicio. Para volver a añadir al invitado local ejecuta `.\play.bat -- --local-client`. Si se pierde el anfitrión, el invitado puede pulsar **R** cuando vuelva a estar disponible.

La pareja local usa solo `127.0.0.1`. Para probar entre dos equipos de una red de confianza, usa la misma versión en ambos y ejecuta estos comandos por separado desde la raíz. Sustituye la IP de ejemplo por la del anfitrión.

```powershell
# En el primer equipo
.\play.bat -- --host
# En el segundo equipo
.\play.bat -- --join=192.168.1.25
```

ENet usa UDP 27841. Puedes añadir `--port=27900` después del rol en ambos equipos. El modo `--host` escucha en las interfaces de red y admite un invitado sin autenticación. No hay servidor de encuentro, retransmisión ni gestión de NAT. Hasta ahora solo se ha validado en un ordenador.

## Sala de calibración independiente

Para la **prueba de ambiente con cámara de seguimiento** abre `tests/calibration/atmosphere.tscn` en Godot y pulsa F6. Desde la terminal, con los recursos importados, ejecuta

```powershell
.\play.bat res://tests/calibration/atmosphere.tscn
```

Cruza el hueco de la izquierda con WASD. Pulsa **G** sin moverte para comparar cuadrícula, materiales con luz neutra y ambiente nocturno. **F** activa la linterna en la vista nocturna. **H** alterna entre pared completa y recorte automático al entrar en el anexo. Prueba a pasar por delante y detrás de la mesa. El infectado sirve de referencia de escala. No hay combate ni red en esta prueba.

La [prueba de ambiente](tests/calibration/verify_atmosphere.gd) se ejecuta con `& $godot --path . --headless --fixed-fps 60 --script res://tests/calibration/verify_atmosphere.gd`. Para medir la oclusión, cambiar la resolución y guardar capturas en `.godot/atm-*.png`, quita `--headless` y añade `-- --capture` con autorización gráfica. Los materiales se regeneran opcionalmente con `node tools/calibration.mjs` y una nueva importación.

### Prueba inicial con cámara fija

Ejecuta `.\play.bat res://tests/calibration/room.tscn` desde la raíz o abre la escena con F6 en Godot. Usa WASD, ratón, botón derecho para apuntar y F para alternar entre luz neutra y linterna. La cámara encuadra toda la sala. El infectado permanece en reposo y las puertas cerradas. Esta prueba no inicia combate ni sesión de red. El menú sigue abriendo el vestíbulo jugable.

Con los recursos importados, ejecuta `& $godot --path . --headless --fixed-fps 60 --script res://tests/calibration/verify.gd`. Para la comparación gráfica autorizada, quita `--headless` y añade `-- --capture` al final. Las dos vistas quedan en `.godot/original-hall.png` y `.godot/calibration.png`. La prueba también mide profundidad y sombra.

Si tienes Blender, puedes verificar la [proyección aprobada](ART_DIRECTION.md) sin renderizar atlas con `blender -b --factory-startup --offline-mode --python-exit-code 1 --python tests/calibration/check_camera.py`.

## Distancias y habitaciones

[Ground](game/ground.gd) usa 43 unidades de planta por metro. Para una posición o un desplazamiento, `Ground.project(p)` devuelve píxeles lógicos y `Ground.unproject(p)` recupera la planta. Para situar baldosas usa `Ground.TILES * Vector2(u, v)`. La altura se añade aparte con `Ground.UP_PER_METER`.

- Conserva las posiciones físicas de los pies, las velocidades y los mensajes ENet en coordenadas proyectadas. El anfitrión resuelve el movimiento. La réplica interpola la misma trayectoria entre plantas. Las posiciones visuales añaden la alzada del peldaño y la cámara sigue la pendiente continua.
- Usa `Ground.distance(a, b)` y `Ground.within(a, b, alcance)` entre puntos proyectados. Para avanzar o lanzar un rayo según un rumbo de pantalla usa `Ground.along(rumbo, longitud)`. Los alcances del inspector están en unidades de planta.
- Godot barre polígonos de 32 lados que aproximan las huellas circulares proyectadas. `Ground.move` resuelve el deslizamiento en planta. A* usa celdas de 14 × 14 unidades, proyectadas a 14 × 7 px, y comprueba los tramos contra los obstáculos.

La [comparativa de distancias](GAME_DESIGN.md#distancias-en-planta--091) recoge la calibración anterior y la actual.

## Ampliar la mansión

1. En [layout.gd](game/mansion/layout.gd), declara primero las estancias de cada planta con `room`, un `Rect2` en la cuadrícula de baldosas, su nombre y su textura. El mobiliario y la luz se asignan por su posición en planta y los tramos de muro, marcos y puertas por las estancias que tocan. Usa `U` y `V` para los tramos.
2. En un límite compartido, dibuja el muro una vez y reserva el ancho del vano entre dos tramos. Coloca `arch` para un paso abierto o añade la pieza devuelta por `door` a la lista de puertas. El orden de esa lista es el mismo en ambos clientes.
3. Usa `place_furniture` de [floor.gd](game/mansion/floor.gd) con el centro en baldosas, una pieza del catálogo y la dirección de su frente. El atlas, la huella y el oclusor giran juntos. El [flujo de Blender](art-source/README.md#producción-de-mobiliario) explica cómo añadir piezas. La planta incorpora las salas a la región que usa A*.
4. Alinea ambos extremos de [stair_link.gd](game/mansion/stair_link.gd) en la misma planta proyectada. [mansion.gd](game/mansion/mansion.gd) coloca el rellano a partir del último peldaño y eleva su dibujo. Ordena los peldaños y los tramos de barandilla en `Hall/Objects` por su huella en planta. Las dos plantas y el tramo tienen capas físicas propias.
5. Recorre el vano desde ambos lados con y sin linterna, comprueba los pies delante y detrás del mobiliario y repite desde la cámara del invitado.

[Paso por el lateral](devlog/mansion-102-lateral.webp) · [Unión con el rellano](devlog/mansion-102-union.webp) · [Ascenso visto por J1](devlog/mansion-102-coop-escalera.webp)

El [vestíbulo original](game/hall.tscn) se puede ejecutar con `.\play.bat res://game/hall.tscn` y sigue siendo el escenario de las pruebas de regresión.

## Verificar cambios

Tras importar los recursos, ejecuta las pruebas desde la misma terminal. Comprueba que cada proceso termina con código 0 y que los registros del anfitrión y del invitado están libres de errores.

```powershell
& $godot --path . --headless --fixed-fps 60 --script res://tests/mansion.gd
& $godot --path . --headless --script res://tests/mansion.gd -- --local-host --port=27935
& $godot --path . --headless --fixed-fps 60 --script res://tests/power.gd
& $godot --path . --headless --script res://tests/power.gd -- --local-host --port=27936
& $godot --path . --headless --fixed-fps 60 --script res://tests/ground.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/check.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/combat.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/aim.gd
& $godot --path . --headless --script res://tests/menu.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/inventory.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/survivor.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/creature.gd
& $godot --path . --headless --fixed-fps 60 --script res://tests/rescue.gd
& $godot --path . --headless --script res://tests/network_rescue.gd -- --local-host --port=27934
& $godot --path . --headless --script res://tests/network_combat.gd -- --local-host --port=27932
& $godot --path . --headless --script res://tests/network_inventory.gd -- --local-host --port=27933
# Dos procesos ENet. El anfitrión inicia y verifica dos conexiones sucesivas.
& $godot --path . --headless --script res://tests/coop.gd -- --local-host --port=27931
```

Para verificar la cámara, repite el recorrido a frecuencias de render diferentes de la física del juego.

```powershell
foreach ($fps in 60,120,144) { & $godot --path . --headless --fixed-fps $fps --script res://tests/camera.gd }
```

Las siguientes pruebas gráficas requieren autorización para ejecución automática en HEADLESS. La prueba `check` mide la luz tras un sillón y guarda capturas en `.godot/start.png` y `.godot/landing.png`. La prueba `camera` mide el movimiento de una marca fija en pantalla con la ventana inicial a escala 2×. Cada prueba termina sola. La prueba de la mansión compara la profundidad de la escalera en ambos modos y comprueba la restauración de la imagen al desactivar el fundido. Guarda las capturas en `.godot/mansion-*.webp`. Añade `--capture-motion` para guardar fotogramas de la subida, las paradas, los giros y la bajada. La prueba de mobiliario guarda los cuatro encuadres a escala lógica 1:1 en `.godot/muebles-actual-*.png`.

```powershell
& $godot --path . --script res://tests/mansion.gd -- --capture
& $godot --path . --script res://tests/mansion.gd -- --local-host --port=27935 --capture
& $godot --path . --fixed-fps 60 --script res://tests/power.gd -- --capture
& $godot --path . --script res://tests/mansion_furniture.gd -- --actual
& $godot --path . --fixed-fps 60 --script res://tests/check.gd -- --capture
& $godot --path . --fixed-fps 144 --script res://tests/camera.gd -- --pixels
& $godot --path . --script res://tests/coop.gd -- --local-host --port=27931 --capture
& $godot --path . --script res://tests/inventory.gd -- --capture
& $godot --path . --script res://tests/network_inventory.gd -- --local-host --port=27933 --capture
```

## Diario

Añade los hitos al final de [entries.json](devlog/entries.json). Una captura opcional lleva `image` y `alt`. Ejecuta `node tools/devlog.mjs` para generar la página estática y [CHANGELOG.md](CHANGELOG.md). Con `--check` comprueba si están al día. No hace falta servidor ni instalar paquetes.

## Dónde cambiar cada cosa

- [mansion.tscn](game/mansion/mansion.tscn) inicia el sector modular. [encounter.tscn](game/encounter.tscn) comparte la sesión y la interfaz con el vestíbulo de regresión.
- [game/player.gd](game/player.gd) gestiona movimiento y orientación. [game/door.gd](game/door.gd) controla la puerta.
- [game/session.gd](game/session.gd) gestiona las conexiones, los controles de cada jugador y las actualizaciones de estado del anfitrión.
- [power_puzzle.gd](game/mansion/power_puzzle.gd) reúne el estado del circuito y la validación de sus dos mandos.
- [game/inventory](game/inventory) contiene los datos de objetos, las reglas de la cuadrícula y la interfaz. Los iconos de `art/items/` se editan por separado del generador de PNG.
- `art/` contiene los PNG listos para usar. Para redibujarlos de forma opcional, ejecuta `node tools/draw.mjs` desde la raíz con Node 24 y repite la importación. Se sobrescriben los gráficos provisionales. No requiere paquetes npm.
- [art-source](art-source/README.md) documenta el modelo de Blender, las licencias y el render por lotes del superviviente. Para jugar se usan los sprites ya exportados.
- [Diseño](GAME_DESIGN.md), [dirección artística](ART_DIRECTION.md), [hoja de ruta](ROADMAP.md) y [guía de trabajo](AGENTS.md).
