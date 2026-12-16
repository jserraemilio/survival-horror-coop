# Hoja de ruta

## Implementado · Prototipo local 01

- [x] Godot 4.8 estándar, renderizador Compatibility, GDScript y repositorio Git local.
- [x] Vestíbulo con suelo, paredes, muebles, puerta y rellano. Gráficos originales provisionales generados por código.
- [x] Movimiento en ocho direcciones, aceleración, frenado, orientación por ratón y cámara local con límites.
- [x] Colisión por los pies y ordenación por Y. Linterna con sombras, ambiente oscuro y focos cálidos.
- [x] Interacción por proximidad. La puerta cambia su colisión y oclusión al abrirse y evita cerrarse sobre cualquier actor del grupo de jugadores.
- [x] Pruebas reproducibles de movimiento, interacción y colisión. La variante gráfica compara la iluminación con y sin un oclusor.

## Implementado · 0.2.0

- [x] Cuadro y ventana alineados con las paredes. Reloj, cómoda y sillones con volumen y colisiones ajustadas.
- [x] Seguimiento interpolado de cámara y mediciones de desplazamiento en tres direcciones.
- [x] Preferencia local HEADLESS/PREVIEW, lanzadores de Windows y [diario visual](devlog/index.html) generado desde JSON.

## Próxima iteración acordada · Dos jugadores

Objetivo confirmado de usar ENet y multijugador nativo de Godot. Hoy solo se instancia un jugador en partida. La prueba añade un segundo cuerpo sin entrada ni cámara local para validar la separación. Todavía no hay conexiones ni sincronización.

Propuesta técnica para validar en dos ventanas antes de probar entre equipos.

1. Añadir acciones de alojar y unirse por dirección. Instanciar un actor por identificador de par y activar la cámara del local.
2. Probar autoridad del anfitrión sobre posiciones y puerta. Compartir orientación y encendido de la linterna.
3. Verificar que ambos ven la misma puerta, que ninguno queda atrapado y que al desconectarse uno se retira su personaje.

## Pendiente de evaluar

- Legibilidad de la silueta detrás de muebles altos y precisión de los oclusores 2D a la altura de la mano.
- Percepción de velocidad, intensidad del haz y comodidad del seguimiento de cámara.
- Segunda estancia, primer puzle cooperativo y bucle de exploración. El orden depende de la prueba de red.
- Animaciones definitivas, sonido, criaturas, combate, recursos, inventario y progresión quedan para iteraciones futuras.
