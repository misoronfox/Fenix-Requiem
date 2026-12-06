# Checklist de QA firmado — Fénix: Réquiem (F6-04)

**Fecha:** 2026-12-05  
**Cobertura:** 36 enemigos (`catalog.tres`) · 37 escenas de prueba headless (`tests/*.tscn`)  
**Ejecutor:** `tools/run_all_tests.ps1` (timeout máximo de 10 s por escena)

---

## 1. Resultado de la batería automática (37/37 OK)

- **Validación del catálogo:** `validate_enemies.tscn` → `ENEMY_VALIDATION_OK: 36 definiciones`
- **Núcleo (F1):** `enemy_data_test`, `enemy_base_test`, `combat_hitbox_test`, `telegraph_test`, `attack_test`, `projectile_test`, `advanced_attack_test`, `status_effect_test`, `enemy_database_test`, `boss_enemy_test`, `reward_service_test`, `enemy_validation_test`, `debug_overlay_test` → **13/13 OK**
- **Vertical slice Acto I (F2):** `act1_commons_test`, `capataz_test`, `krampus_test`, `act1_arena_test` → **4/4 OK**
- **Comunes Actos II–VI (F3):** `act2_commons_test`..`act6_commons_test` → **5/5 OK**
- **Minijefes Actos II–VI (F4):** `profeta_test`, `heraldo_test`, `alguacil_test`, `carcelero_test`, `eco_fenix_test` → **5/5 OK**
- **Jefes Actos II–VI (F5):** `cthulhu_test`, `tifon_test`, `pazuzu_test`, `luzbell_test`, `randall_test` → **5/5 OK**
- **Cierre (F6) y diseño:** `balance_test`, `performance_stress_test`, `accessibility_test`, `fenix_design_test` → **4/4 OK**

---

## 2. Plantillas de QA (§9 de `PLAN_ENEMIGOS.md`)

- [x] **QA-MELEE:** telegrafía previa, daño solo en `ACTIVE`, recuperación >= 0.5 beats, recompensa única.
- [x] **QA-RANGED:** proyectil/línea telegrafiados, limpieza por lifetime/impacto/pared, stacks de estado acotados.
- [x] **QA-FLYING:** altura de vuelo estable, retorno tras recuperación, sin bloqueo fuera de arena.
- [x] **QA-CHARGER:** dirección fijada en `WINDUP`, hitbox solo en carrera, detención en paredes (`stop_on_wall`).
- [x] **QA-HEAVY:** superarmadura parcial (`stagger_resistance`), interrupción con golpe pesado, recuperación amplia.
- [x] **QA-MINIBOSS:** selector por distancia, una fase única (`_can_transition() == false`), recompensa única (`detonation`, echoes o lore).
- [x] **QA-BOSS:** umbrales de fase ordenados, transición invulnerable, `damage_multiplier` propagado, reloj musical intacto en corte de Randall Flagg (`RANDALL_TESTS_OK`).
