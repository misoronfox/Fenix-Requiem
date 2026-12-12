# Fénix: Réquiem — Assets Acto I

Pixel art generado con PixelLab a partir de las ilustraciones del equipo. Escalar SIEMPRE con filtro *nearest* (sin suavizado).

| Carpeta | Contenido |
|---|---|
| `01_Personaje_Fenix/` | Agente Fénix: 15 animaciones (idle, arranque, caminar, acelera, correr, golpe1-3, emboscada, emboscada2, detonacion, ascendente, salto, danio, muerte). Mira a la DERECHA. `fenix_sprites.json`: tamaño de cuadro, cuadros, fps, bucle y `pivote_pies` para alinear lienzos distintos. `frames/`: cuadros sueltos. |
| `02_Enemigos_Acto1/` | Diablillo de Cenizas, Espectro de la Opulencia, Flagelante de Escarcha, Verdugo de la Torre, Capataz de las Cadenas (minijefe), Krampus (jefe). Cada uno: idle, caminar, ataque, danio, muerte + retrato estático. Miran a la IZQUIERDA. Datos en `enemigos_acto1.json`. |
| `03_Tilesets_Acto1/` | Tiles 32x32 vista lateral: `torre_piedra` (piedra gótica con nieve) y `torre_hierro` (hierro oxidado con cadenas). Variantes: base, `_godot` (autotile 3x3), `_wang`, y `.json` con bordes. |
| `04_Fondos_Acto1/` | `1_cielo` (fijo), `2_lejano` y `3_medio` (paralaje, repetibles en horizontal), `4_interior` (salas de la torre). Velocidades sugeridas: 0.1 / 0.3 / 0.6, tiles 1.0. |
| `05_Previews/` | Videos y una escena de referencia para ver cómo se ve todo. |

Cada sprite sheet es una tira horizontal: ancho de cuadro = ancho total / cuadros.

Pendiente: ataques extra del Capataz y Krampus, actos II–VI.
