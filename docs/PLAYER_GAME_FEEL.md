# Ajustes locales de control de la Agente Fenix

Esta rama mejora la respuesta de la protagonista. Tras validar con Godot 4.8 se
incluyeron dos correcciones tecnicas minimas del Stage 1 y una correccion de
datos del Verdugo; no se cambio el diseno visual, el HUD ni las mecanicas del
mapa.

## Movimiento

- Aceleracion rapida en suelo y frenado mas firme.
- Control aereo mas suave, conservando inercia.
- Tolerancia de 0,10 segundos para saltar despues de abandonar un borde.
- Salto anticipado de 0,12 segundos antes de tocar el suelo.
- Altura variable: soltar el boton antes produce un salto corto.
- Caida ligeramente mas rapida para que el aterrizaje se sienta preciso.
- Se mantiene el doble salto desbloqueable.

## Combate

- Los ataques pulsados hasta 0,14 segundos antes se guardan y ejecutan cuando
  termina el bloqueo de la accion anterior.
- Emboscada Ignea acepta la direccion pulsada al activarse.
- Cada golpe incorpora un avance corto y creciente para mantener el contacto.

## Audio

- Desenfundado y golpes usan reproductores distintos, por lo que el primer golpe
  ya no elimina el sonido de desenfundar.
- El WAV `ataque_daga_3` contiene tres impactos separados. Cada paso del combo
  reproduce solo su fragmento correspondiente, con duraciones entre 0,32 y 0,42
  segundos.
- Emboscada, dano, Detonacion y Fenix Ascendente tienen limites acordes con sus
  animaciones para evitar voces que continuen despues de la accion.
- La daga permanece fuera diez segundos desde el ultimo golpe y luego se guarda.

## Lista de prueba manual

1. Pulsar Z una sola vez con la daga guardada: deben oirse desenfunde e impacto.
2. Completar el combo con Z: cada golpe debe sonar una sola vez y terminar rapido.
3. Volver a golpear antes de diez segundos: no debe repetirse el desenfunde.
4. Esperar diez segundos: debe sonar el guardado y la daga debe quedar envainada.
5. Probar saltos cortos y largos soltando Espacio en momentos diferentes.
6. Pulsar salto justo antes de aterrizar y justo despues de abandonar un borde.
7. Pulsar Z ligeramente antes de terminar el golpe anterior para comprobar la
   cola de entrada.

## Correcciones detectadas con Godot 4.8

- La capa `Decoration` del Stage 1 existe explicitamente y no genera colisiones.
- La protagonista aparece apoyada sobre el suelo desde el primer fotograma.
- El Verdugo conserva su arquetipo pesado y ahora registra la etiqueta `heavy`,
  necesaria para las alertas de Coda y el grupo `heavy_enemies`.
- El antiguo acceso `animations/diablillo.tscn` abre la escena real del
  Diablillo y ya no depende del script eliminado `enemyAnimatorTree.gd`.
- Las 39 escenas de prueba automatizadas terminan correctamente.
