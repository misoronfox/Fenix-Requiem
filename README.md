# Réquiem de Acero — prototipo (Godot 4.3)

1. Abrir Godot 4.3 o superior → Importar → seleccionar `project.godot`.
2. Presionar F5.

Controles de la Agente Fenix:

- A/D o flechas: moverse.
- Espacio, W o Arriba: saltar y doble salto al obtener las botas tacticas.
- J/Z: Arremetida Ritmica, combo de tres golpes.
- Q: Emboscada Ignea, avance con salto y patada de fuego.
- E: Detonacion Fenix cuando se desbloquee tras el primer minijefe.
- R: Fenix Ascendente cuando su carga llegue al 100 %.
- L o Shift: Tempo Lento.
- 1/2/3: comprar mejoras en el armero cuando estes cerca.

Tras permanecer quieta durante tres segundos, la protagonista baila siguiendo
el pulso real de la cancion. Moverse o ejecutar cualquier accion cancela el baile.

## Progresion del documento de diseno

Los mapas y jefes definitivos deben entregar las recompensas llamando
`player.unlock_progression_reward(id)`. Los identificadores son:

- Acto I, primer minijefe: `detonation`.
- Acto I, jefe: `tactical_headphones` para musica y dano dinamicos por adrenalina.
- Acto II, jefe: `propulsor_boots` para ampliar Emboscada Ignea.
- Actos II/III, sala secreta: `reinforced_suit` para perder solo un nivel de adrenalina al recibir dano.
- Acto III, jefe: `resonant_dagger` para dano adicional y onda conica al beat.
- Acto IV, jefe: `fireproof_bracers` para ampliar y recargar antes Detonacion.
- Acto V, altar oculto: `phoenix_overload` para chispas residuales, carga acelerada del ultimate y pulso automatico de Coda.

Coda ya funciona como radar. Los enemigos finales solo deben agregarse a los
grupos `heavy_enemies`, `minibosses`, `bosses` o `vulnerable_bosses` para
activar sus alertas. La historia de la Agente, Randall Flagg y el Soldado Fenix
queda estructurada en `scripts/fenix_design_data.gd` para dialogos y cinematicas.

Golpea justo en el pulso de la música para obtener ¡PERFECTO!

## Cambiar la música por la del grupo
En `scripts/conductor.gd`, dentro de `_ready()`, reemplazar la pista provisoria:

    set_track(load("res://audio/tema_nivel1.ogg"), 140.0)   # BPM real de la canción

La canción debe empezar exactamente en el primer pulso (sin silencio al inicio).

## Audio de la Agente Fenix y Coda

Los efectos entregados en `PROTA Y CODA.zip` estan integrados en:

- `assets/audio/player/` (7 SFX en `scripts/player.gd`): desenfunde (`prep_desenfunde.wav`), segundo y tercer golpe del combo (`ataque_daga_2.wav`, `ataque_daga_3.wav`), Emboscada Ignea (`emboscada_ignea.wav`), dano recibido (`dano_recibido.wav`), Detonacion Fenix (`detonacion_fenix.wav`) y Fenix Ascendente (`fenix_ascendente.wav`). La daga permanece envainada mientras la Agente no ataca; tras un ataque permanece en su mano durante diez segundos y luego se guarda reutilizando `prep_desenfunde.wav`.
- `assets/audio/coda/` (8 lineas de enlace tactico en `scripts/coda.gd`): `confirmar.wav` (habilidades listas/desbloqueadas y checkpoints), `entendido.wav` (pulso de apoyo y reincorporacion), `alerta.wav` (hordas, minijefes y jefes), `objetivo.wav` (unidades pesadas y ventanas vulnerables), `cuidado.wav` (jugadora rodeada o vida critica), `ruta_libre.wav` (amenazas despejadas), `senal_perdida.wav` (caida/Game Over) y `buen_trabajo.wav` (jefe derrotado).

## Documentación de enemigos

- [Plan de implementación de los 36 enemigos](docs/PLAN_ENEMIGOS.md): alcance, fases, catálogo, tareas, QA y decisiones confirmadas.
- [Arquitectura de enemigos](docs/ARQUITECTURA_ENEMIGOS.md): jerarquía, contratos congelados, modelo de datos, ataques, fases y convenciones.

El estado de las tareas vive en `docs/PLAN_ENEMIGOS.md` (sección 6). Cada tarea completada se marca allí y se entrega mediante un PR.
