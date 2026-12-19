# Producción de arte

El piloto usa Blender 4.5.17 LTS en Windows. El modelo editable, con ropa, esqueleto, acciones y texturas empaquetadas, es [survivor.blend](survivor.blend). Godot carga el atlas y el recurso de animaciones desde [art/survivor](../art/survivor). El concepto de vestuario es [survivor-concept.png](survivor-concept.png).

## Regeneración

Desde PowerShell, en la raíz del proyecto:

```powershell
.\tools\art\setup.ps1 -BlenderOnly
.\tools\art\render.ps1 -Preview
.\tools\art\render.ps1
```

El primer comando prepara Blender portátil en el perfil local. La previsualización guarda hojas reducidas en `.godot/art-pilot/preview-survivor*.png`. El render completo vuelve a generar los atlas PNG, los metadatos de proyección y `SpriteFrames`. Godot importa esos ficheros al abrir el proyecto o al ejecutar `--headless --import`. Se puede volver a renderizar el modelo empaquetado con Blender solo.

Para reconstruir el modelo desde los insumos CC0, ejecuta `.\tools\art\setup.ps1` y luego `.\tools\art\render.ps1 -RebuildModel`. El instalador comprueba SHA-256, usa un perfil aislado para MPFB y conserva descargas e intermedios en `.godot/art-pilot/`. El perfil de juego HEADLESS/PREVIEW solo se aplica al lanzar ventanas.

[build_survivor.py](../tools/art/build_survivor.py) adapta los clips al esqueleto de producción, añade los materiales y exporta un modelo independiente del complemento. [render_sprites.py](../tools/art/render_sprites.py) genera las ocho vistas, rasteriza a 2×, aplica una máscara de cobertura y fija los niveles de color. Rechaza celdas vacías y contenido que llegue al borde. Las celdas estándar tienen el pivote `(48, 76)` y las de caída, `(80, 108)`. Las dos sitúan el pivote 28 píxeles por debajo del centro, por lo que comparten el desplazamiento del sprite en Godot. El exportador proyecta la boca de la pistola para colocar el destello en cada vista.

La versión 0.7 contiene 1.024 fotogramas repartidos en cinco atlas. `survivor_clips.py` define las acciones fuente, el muestreo y la cadencia visual. La recarga se selecciona por fase de gameplay. La marcha y la marcha apuntando se muestrean por distancia en Godot. Durante la preparación del modelo, el reposo y el apuntado quieto ajustan la separación de los tobillos y la extensión de las piernas. La flexión se calcula hacia delante para que la rodilla siga la línea de la cadera al tobillo vista de frente o de espaldas. La empuñadura se coloca según el hueco que forman los dedos medio y anular en la pose de apuntado. El arma sigue el hueso de la mano durante la animación. Las referencias de apoyo, proyección, exportación y comprobaciones pueden reutilizarse con otro esqueleto y clips.

Desde 0.9 se añaden 208 fotogramas en dos atlas. El descenso a la rodilla y el gesto de asistencia parten de `Fixing_Kneeling` de UAL1. La recuperación reutiliza el descenso en sentido inverso. La caída definitiva desde la rodilla mezcla esa pose con `Death01`.

## Civil infectado

`.\tools\art\render.ps1 -Creature` exporta los 536 fotogramas de [creature.blend](creature.blend) a [art/creature](../art/creature). Admite `-Preview` y `-RebuildModel` como el superviviente. Usa la misma proyección, iluminación y pivotes. El comando de reconstrucción utiliza los dos paquetes Quaternius que prepara `setup.ps1`. No hace falta cargar MPFB para renderizar el modelo empaquetado.

[build_creature.py](../tools/art/build_creature.py) adapta la figura, desgarra una manga y prepara el moteado de piel y la ropa. Se conservó el reparto desigual de apoyos del ciclo zombi de UAL2. El reposo y la marcha se ajustaron para que la cabeza se lea desde el frente. `Zombie_Scratch` aporta el gesto del brazo derecho. [creature_clips.py](../tools/art/creature_clips.py) lo muestrea en preparación, golpe y recuperación para situar el contacto en la fase activa. `Hit_Chest` se mezcla con la postura encorvada y `Death01` se adapta a una caída con una pierna y un brazo en posiciones distintas. La marcha avanza por distancia recorrida y el ataque se muestrea con el tiempo autoritativo de Godot.

## Procedencia

| Recurso | Uso y licencia |
| --- | --- |
| [Blender 4.5.17 LTS](https://www.blender.org/releases/4-5/) | Aplicación GPL. Se usa para producir y renderizar los sprites. |
| [MPFB 2.0.18](https://extensions.blender.org/add-ons/mpfb/) y [MakeHuman System Assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) | Complemento GPL-3.0-or-later. Malla, pesos, vestuario `male_casualsuit05`, botas `shoes03`, pelo `short01` y piel `middleage_caucasian_male` de los recursos CC0. El superviviente usa materiales modificados y mochila, pañuelo, correas y pistola originales. El infectado usa también `male_casualsuit03`, `shoes04` y `short02` del mismo paquete, con geometría desgarrada y materiales propios. |
| [Quaternius Universal Animation Library Standard](https://quaternius.itch.io/universal-animation-library) | CC0. Se adaptan `Idle_Loop`, `Walk_Loop`, `Pistol_Aim_Neutral`, `Pistol_Shoot`, `Pistol_Reload`, `Hit_Chest`, `Death01`, `Interact`, `PickUp_Table` y `Fixing_Kneeling`. Las variantes en movimiento combinan el ciclo de piernas con el gesto del torso. |
| [Quaternius Universal Animation Library 2 Standard](https://quaternius.itch.io/universal-animation-library-2) | CC0. Se adaptan `Zombie_Idle_Loop`, `Zombie_Walk_Fwd_Loop` y `Zombie_Scratch` para el civil infectado. |
| Diseño de vestuario | Concepto original generado con la herramienta integrada de OpenAI a partir de la referencia visual del proyecto. Sirve de guía para el modelo y queda fuera de Godot. |

El concepto se generó con esta indicación.

> Stylized-concept reference sheet for our ORIGINAL isometric survival horror game, one adult survivor with realistically proportioned lean build, late 30s, close-cropped dark brown hair, natural human face. Full body and boots always visible. Same character in two adjacent orthographic modeling views, front three-quarter and rear three-quarter, no labels. Subdued olive gray weathered canvas field jacket, faded dark charcoal cargo trousers with knee wear, dark leather lace-up work boots, compact dark russet canvas utility pack with straps, subtle muted red neckerchief. Natural clothing construction and pockets, purposeful civilian survival gear. Restrained realism and grounded proportions, volume and clear garment silhouette at small scale. Neutral gentle studio light and plain warm charcoal backdrop. Our supplied mansion reference is mood and materials only. Original outfit and silhouette, no imitation of any game artwork, no graphic violence. Concept art for a 3D model, no UI.

## Producción de mobiliario

[mansion-furniture.blend](mansion-furniture.blend) contiene las cuatro piezas originales, con mallas y materiales editables y sin recursos externos. El método reutiliza la cámara ortográfica a 30°, los 43 px por metro de planta, la luz base de los personajes y la reducción a píxel 2×. El indicador de escala vertical es 37,24 px/m. El render mantiene la cámara inmóvil y gira la pieza en intervalos de 90°.

| Pieza | Ancho × fondo × alto (m) | Huella (m) | Sección de sombra a 1,10 m (m) |
| --- | --- | --- | --- |
| Reloj | 0,64 × 0,40 × 2,18 | 0,64 × 0,37 | 0,52 × 0,295 |
| Butaca | 0,94 × 0,94 × 1,03 | 0,89 × 0,89 | Libre |
| Cómoda | 1,24 × 0,63 × 0,94 | 1,15 × 0,535 | Libre |
| Estantería | 1,63 × 0,47 × 2,12 | 1,63 × 0,45 | 1,49 × 0,385 |

1. Decide la envolvente y la huella en metros. Separa el modelo en una colección con un nodo vacío raíz del mismo nombre. Su origen corresponde al centro de apoyo, con el suelo en Z = 0 y el frontal hacia −Y. Escribe el ancho y fondo de la huella en `footprint_m`, las tres cotas en `size_m` y `wall_sort` si la pieza se adosa. Añade `occluder_m` cuando tenga volumen a la altura de la mano.
2. Construye los volúmenes y revisa la silueta antes de añadir veta, desgaste y herrajes. Usa las superficies y la luz del [concepto](../references/concept.png) como referencia. Reserva los detalles de mayor contraste para lo que se distinga a escala lógica, como la esfera, los tiradores y las baldas.
3. Ejecuta `.\tools\art\render-furniture.ps1`. El exportador comprueba proyección, dimensiones, apoyo, contenido y márgenes. Escribe [el atlas](../art/furniture/mansion.png) y [el catálogo de Godot](../game/mansion/furniture_catalog.gd). Cada fila contiene las cuatro vistas y cada celda de 160 px conserva el pivote (80, 108). `-RebuildModel` también reconstruye el archivo desde [build_furniture.py](../tools/art/build_furniture.py) y sobrescribe las ediciones directas del archivo Blender.
4. Importa los recursos con Godot y coloca la pieza en `layout.gd` con `place_furniture` y el rumbo del frontal (`POS_V`, `POS_U`, `NEG_V`, `NEG_U`). Godot intercambia ancho y fondo cuando el frente mira a U. El reloj y la estantería se ordenan por el centro del borde posterior. Los muebles exentos se ordenan por el centro de apoyo. El oclusor usa la sección a la altura de la mano y sube con la planta junto al sprite.
5. Rodea el mueble con el superviviente, prueba la linterna y cruza el umbral. Compara los encuadres con `tests/mansion_furniture.gd` y revisa el resultado a la distancia normal de cámara.
