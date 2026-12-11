# Réquiem de Acero — prototipo (Godot 4.3)

1. Abrir Godot 4.3 o superior → Importar → seleccionar `project.godot`.
2. Presionar F5.

Controles de la Agente Fenix:

- A/D o flechas: moverse.
- Espacio, W o Arriba: saltar; el punto amarillo de la demo habilita temporalmente el doble salto.
- J/Z: Arremetida Ritmica, combo de tres golpes.
- Q: Emboscada Ignea, avance con salto y patada de fuego.
- E: Detonacion Fenix cuando se desbloquee tras el primer minijefe.
- R: Fenix Ascendente cuando su carga llegue al 100 %.

Tras permanecer quieta durante tres segundos, la protagonista baila siguiendo
el pulso real de la cancion. Moverse o ejecutar cualquier accion cancela el baile.

## Progresion del documento de diseno

Los mapas y jefes definitivos deben entregar las recompensas llamando
`player.unlock_progression_reward(id)`. Los identificadores son:

- Acto I, primer minijefe: `detonation`.
- Acto I, jefe: `tactical_headphones` para musica y dano dinamicos por adrenalina.
- Acto II, jefe: `propulsor_boots` para ampliar la distancia, el dano y el empuje de Emboscada Ignea.
- Actos II/III, sala secreta: `reinforced_suit` para perder solo un nivel de adrenalina al recibir dano.
- Acto III, jefe: `resonant_dagger` para dano adicional y onda conica al beat.
- Acto IV, jefe: `fireproof_bracers` para ampliar y recargar antes Detonacion.
- Acto V, altar oculto: `phoenix_overload` para chispas residuales, carga acelerada del ultimate y pulso automatico de Coda.

Coda ya funciona como radar. Los enemigos finales solo deben agregarse a los
grupos `heavy_enemies`, `minibosses`, `bosses` o `vulnerable_bosses` para
activar sus alertas. La historia de la Agente, Randall Flagg y el Soldado Fenix
queda estructurada en `scripts/fenix_design_data.gd` para dialogos y cinematicas.

Golpea justo en el pulso de la música para obtener ¡PERFECTO!

El controlador contiene exclusivamente el kit, la progresion, Coda y el lore
definidos en el documento de diseno. La unica funcion adicional es el baile
ritmico solicitado para la inactividad. Como excepcion temporal de la demo, el
punto amarillo de la primera etapa habilita doble salto; no forma parte de las
Botas con Propulsores ni de la progresion oficial del documento.

## Cambiar la música por la del grupo
En `scripts/conductor.gd`, dentro de `_ready()`, reemplazar la pista provisoria:

    set_track(load("res://audio/tema_nivel1.ogg"), 140.0)   # BPM real de la canción

La canción debe empezar exactamente en el primer pulso (sin silencio al inicio).

## Documentación de enemigos

- [Plan de implementación de los 36 enemigos](docs/PLAN_ENEMIGOS.md): alcance, fases, catálogo, tareas, QA y decisiones confirmadas.
- [Arquitectura de enemigos](docs/ARQUITECTURA_ENEMIGOS.md): jerarquía, contratos congelados, modelo de datos, ataques, fases y convenciones.

El estado de las tareas vive en `docs/PLAN_ENEMIGOS.md` (sección 6). Cada tarea completada se marca allí y se entrega mediante un PR.
