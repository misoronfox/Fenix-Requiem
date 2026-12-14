# Fénix Réquiem — Local 55 (Acto 1)

Versión local de prueba. No fue subida a GitHub.

## Protagonista

- Recupera la movilidad fluida anterior: aceleración terrestre y aérea,
  frenado, coyote time, buffer de salto y altura variable.
- Sin Botas Tácticas: salto base más bajo (`-285`).
- Con Botas Tácticas: salto estándar (`-330`) y segundo salto (`-310`).
- La nueva Agente Fénix vuelve a bailar después de 3 segundos quieta. El
  balanceo se sincroniza con el pulso de la canción.
- Se conservan combate, bloqueo, baile rítmico, daga, Tempo Lento y poderes de
  la versión anterior.

## Acto 1

- Pickup de doble salto con icono de Botas Tácticas pixel art.
- Los siete enemigos normales fueron redistribuidos; el jefe no fue movido.
- Los enemigos actualizan su orientación antes de pensar o atacar para mirar a
  Fénix incluso cuando ella cruza detrás.
- Se rellenó el vacío bajo los enemigos 2 y 3 con el mismo piso nevado y
  colisión continua.
- La barrera de Krampus quedó detrás de la protagonista y apoyada en el piso.
- Los enemigos con sprite ya no fuerzan un redibujado completo cada frame.
- Se corrigió el error al desactivar un pickup dentro de `body_entered`.
- El Verdugo del Acto 1 recuperó la etiqueta `heavy` correspondiente.

## Verificación

Pasaron 10/10 pruebas enfocadas en el Acto 1 y la protagonista.
