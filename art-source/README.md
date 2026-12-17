# Producción de personajes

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

## Procedencia

| Recurso | Uso y licencia |
| --- | --- |
| [Blender 4.5.17 LTS](https://www.blender.org/releases/4-5/) | Aplicación GPL. Se usa para producir y renderizar los sprites. |
| [MPFB 2.0.18](https://extensions.blender.org/add-ons/mpfb/) y [MakeHuman System Assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) | Complemento GPL-3.0-or-later. Malla, pesos, vestuario `male_casualsuit05`, botas `shoes03`, pelo `short01` y piel `middleage_caucasian_male` de los recursos CC0. El modelo usa materiales modificados y mochila, pañuelo, correas y pistola originales. |
| [Quaternius Universal Animation Library Standard](https://quaternius.itch.io/universal-animation-library) | CC0. Se adaptan `Idle_Loop`, `Walk_Loop`, `Pistol_Aim_Neutral`, `Pistol_Shoot`, `Pistol_Reload`, `Hit_Chest`, `Death01`, `Interact` y `PickUp_Table`. Las variantes en movimiento combinan el ciclo de piernas con el gesto del torso. |
| [Quaternius Universal Animation Library 2 Standard](https://quaternius.itch.io/universal-animation-library-2) | CC0. Evaluada en Blender. Incluye `Zombie_Idle_Loop`, `Zombie_Walk_Fwd_Loop` y `Zombie_Scratch`. Candidata para la siguiente fase del enemigo. |
| Diseño de vestuario | Concepto original generado con la herramienta integrada de OpenAI a partir de la referencia visual del proyecto. Sirve de guía para el modelo y queda fuera de Godot. |

El concepto se generó con esta indicación.

> Stylized-concept reference sheet for our ORIGINAL isometric survival horror game, one adult survivor with realistically proportioned lean build, late 30s, close-cropped dark brown hair, natural human face. Full body and boots always visible. Same character in two adjacent orthographic modeling views, front three-quarter and rear three-quarter, no labels. Subdued olive gray weathered canvas field jacket, faded dark charcoal cargo trousers with knee wear, dark leather lace-up work boots, compact dark russet canvas utility pack with straps, subtle muted red neckerchief. Natural clothing construction and pockets, purposeful civilian survival gear. Restrained realism and grounded proportions, volume and clear garment silhouette at small scale. Neutral gentle studio light and plain warm charcoal backdrop. Our supplied mansion reference is mood and materials only. Original outfit and silhouette, no imitation of any game artwork, no graphic violence. Concept art for a 3D model, no UI.
