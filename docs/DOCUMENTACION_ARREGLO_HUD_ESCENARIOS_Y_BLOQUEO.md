# Arreglo local: HUD, escenarios y bloqueo

Fecha: 13 de diciembre de 2026  
Rama local: `fix/arreglo-hud-escenarios-movilidad-original`

## Objetivo

Crear una variante local comparable con la version de movilidad fluida. Esta
variante conserva la movilidad original anterior al cambio #46 y corrige los
problemas visuales y de jugabilidad observados durante la prueba del Stage 1.

Nada de esta rama se sube a GitHub sin aprobacion posterior.

## Problemas reportados

1. Al saltar, el piso desaparece o queda fuera de la vista.
2. Al desplazarse, las imagenes PNG del fondo se cortan.
3. La animacion o presentacion de Fenix se deforma o cambia de forma extraña al
   saltar.
4. Algunos enemigos aparecen parcialmente enterrados en el piso.
5. Al reiniciar desde checkpoint despues de morir ante el jefe, la vida del jefe
   conserva el daño de la pelea anterior.
6. Falta una accion defensiva de bloqueo.
7. Falta una respuesta sonora al bloquear un golpe correctamente.
8. Falta la barra inferior que muestra el ritmo de la cancion.
9. El HUD y especialmente la barra de vida ocupan demasiado ancho.
10. La barra de vida dibuja un rectangulo rojo demasiado grande detras del texto.
11. El juego queda pequeño y rodeado por un marco negro dentro de la ventana.

## Criterios de aceptacion

### Movilidad original

- Restaurar aceleracion, gravedad, salto y control aereo anteriores al cambio
  local #46.
- No mezclar esta variante con el salto asistido, altura variable ni aceleracion
  nueva de la version fluida.
- Mantener las correcciones posteriores de escenas, audio y dependencias.

### Camara, piso y fondos

- La camara debe conservar el suelo visible durante el salto normal.
- Los limites verticales no deben dejar ver espacios vacios fuera del escenario.
- Las capas de paralaje deben cubrir todo el recorrido horizontal sin cortes.
- El Stage 1 debe conservar sus colisiones, checkpoints y limites jugables.

### Fenix y enemigos

- La animacion de salto debe mantener el pivote de pies y la escala coherentes.
- Los enemigos deben apoyar los pies en el suelo al aparecer y al reiniciarse.
- Ningun ajuste visual debe cambiar daño, vida o comportamiento de combate.

### Reinicio del jefe

- Reiniciar desde checkpoint debe restaurar la vida completa del jefe.
- Tambien debe limpiar fases, estados, ataques activos y estado de arena.
- La nueva pelea debe comportarse igual que el primer intento.

### Bloqueo

- Mantener Flecha Abajo activa el bloqueo mientras Fenix esta viva y puede actuar.
- Un golpe bloqueado no debe aplicar el daño normal ni interrumpir como un golpe
  recibido.
- Debe reproducirse un sonido corto de impacto defensivo una vez por golpe.
- Debe existir una respuesta visual clara y no bloquear permanentemente el
  movimiento despues de soltar la tecla.

### HUD y ritmo

- Recuperar una barra inferior sincronizada con el pulso de la cancion.
- Mostrar visualmente la ventana de precision ritmica.
- Reducir el ancho de la barra de vida y mantener legibles vida, adrenalina,
  cargas y habilidades.
- El relleno rojo debe quedar contenido dentro de una barra compacta, sin un
  bloque rojo grande detras de los textos.
- El HUD no debe tapar una parte importante del escenario en 480 x 270.

### Presentacion en pantalla

- Permitir escalado fraccional para usar todo el espacio disponible en la
  ventana de juego integrada de Godot.
- Mantener la relacion de aspecto y ampliar el area visible cuando sea necesario,
  sin rodear el juego con un marco negro.

## Verificacion prevista

- Pruebas automatizadas de jugador, HUD, Stage 1, jefe y reinicio.
- Suite completa del proyecto en Godot 4.8.
- Revision visual jugando el Stage 1: caminar, saltar, combatir, bloquear, morir
  ante el jefe y reiniciar desde checkpoint.
- Entrega en una carpeta/ZIP cuyo nombre incluya `Fenix-Requiem` y
  `Arreglo-HUD-y-demas`.

## Punto de control guardado — 13 de diciembre de 2026

Completado localmente:

- Movilidad original restaurada para compararla con la variante fluida.
- Bloqueo al mantener Flecha Abajo, con sonido y respuesta visual.
- HUD de vida reducido y barra inferior de ritmo recuperada.
- Escalado fraccional para ocupar la ventana sin marco negro.
- Camara vertical, limites y repeticion de fondos corregidos.
- Alineacion uniforme de los enemigos con el piso.
- Reinicio del jefe con vida, fase, ataques y arena restaurados.
- Suite completa: 39 de 39 pruebas aprobadas en Godot 4.8.

Revision visual completada:

- El juego usa escalado fraccional y ocupa el viewport disponible sin el marco
  negro provocado por el escalado entero anterior.
- El HUD de vida es compacto y no tapa una parte importante del escenario.
- La barra inferior de ritmo aparece y pulsa con la musica.
- Durante el salto, el piso sigue visible y la silueta de Fenix mantiene su
  escala y pivote.
- Los tres fondos usan exactamente sus anchos reales (640, 1342 y 1428 px) y
  se repiten diez veces, cubriendo el recorrido completo.
- Godot no mostro errores ni advertencias de ejecucion del juego.
- No se encontraron defectos adicionales que requirieran cambiar el codigo.

Entrega local:

- Carpeta y ZIP: `Fenix-Requiem-Arreglo-HUD-y-demas-Local-49-2026-12-13`.
- Esta documentacion se entrega tambien como archivo separado.
- Nada de esta variante fue subido a GitHub.

## Segunda correccion visual solicitada

La prueba del usuario revelo problemas que no aparecian en la primera revision.
Se reemplazaron las soluciones parciales por estas correcciones definitivas:

- La vida usa ahora una barra personalizada de 5 px logicos; ya no depende de
  la altura minima del `ProgressBar` del tema de Godot.
- La barra de ritmo se movio a la zona superior central.
- La vida del jefe se centro debajo del ritmo para evitar superposiciones.
- La camara del Stage 1 conserva una posicion vertical fija: sigue el avance
  horizontal, pero no sube con Fenix durante el salto.
- Espectro1 y Flagelante2 se movieron desde columnas con muros elevados a dos
  zonas de suelo plano, separados por mas de 160 px.
- Jugadora y enemigos ya no colisionan como cuerpos; el combate conserva sus
  hitboxes, pero nadie puede apilarse o pararse sobre Fenix.
- La Killzone se extendio desde antes del inicio hasta despues del final del
  mapa. Caer al retroceder ahora provoca muerte y Game Over.
- La revision visual independiente confirmo HUD, ritmo, enemigos y jefe.
- La suite completa vuelve a aprobar 39 de 39 pruebas en Godot 4.8.

Esta segunda correccion sigue siendo exclusivamente local y reemplaza la
entrega `Local-49` por una nueva entrega `Local-51`.

## Ajuste final de suelo, checkpoints, audio y orientacion

La revision final solicitada incorpora estos cambios sin modificar el diseño
del mapa ni subir archivos a GitHub:

- La camara vertical del Stage 1 se centro en `y = 489`, de modo que la parte
  inferior completa del suelo coincide con el borde inferior del viewport.
- El suelo permanece fijo y visible cuando Fenix salta; la camara solo sigue
  el desplazamiento horizontal.
- Los checkpoints intermedio, previo al jefe y de arena quedaron apoyados en
  la superficie real de sus respectivos pisos, sin flotar 16 px.
- Los puntos amarillos reproducen un sonido corto de recompensa al recogerlos.
- El punto azul de doble salto usa un sonido ascendente diferente.
- Los checkpoints reproducen una confirmacion audible al activarse.
- Todos los enemigos actualizan su orientacion visual hacia Fenix en cada
  frame, incluso si estan atacando o aturdidos. Una carga ya iniciada mantiene
  su trayectoria para no romper la mecanica, pero el enemigo da la cara de
  inmediato cuando Fenix cruza a su espalda.

Verificacion de esta entrega:

- Pruebas especificas de Stage 1 y EnemyBase aprobadas.
- Suite completa: 39 de 39 pruebas aprobadas en Godot 4.8.
- Revision visual dentro del juego: Fenix salto y se desplazo sin que el suelo
  desapareciera; el piso se mantuvo pegado al borde inferior.
- Godot no mostro errores de ejecucion durante la prueba visual.
- Entrega nueva: `Fenix-Requiem-Arreglo-HUD-y-demas-Local-52-2026-12-13`.
- Estado: exclusivamente local, sin push ni modificacion de GitHub.
