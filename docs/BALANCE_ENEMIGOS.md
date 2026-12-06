# Tabla de balance por acto — Fénix: Réquiem (F6-01)

**Fecha:** 2026-12-05  
**Validación automática:** `tests/balance_test.tscn` (`BALANCE_TESTS_OK`)

---

## 1. Curva de HP y recompensas por acto

| Acto | Comunes (HP mín–máx) | Minijefe (HP) | Jefe (HP) | Recompensa de jefe |
|---|---|---|---|---|
| I — Puerto / Torre | 30 – 80 | Capataz (160) | Krampus (320) | `tactical_headphones` |
| II — Abismo | 28 – 110 | Profeta Sumergido (350) | Cthulhu (750) | `propulsor_boots` |
| III — Brecha Volcánica | 35 – 120 | Heraldo de la Abominación (450) | Tifón (900) | `resonant_dagger` |
| IV — Plaga | 38 – 140 | El Alguacil Pestilente (500) | Pazuzu (850) | `fireproof_bracers` |
| V — Averno | 45 – 150 | El Carcelero de los Condenados (600) | LuzBell (1000) | Progreso al Acto VI |
| VI — Pesadilla | 48 – 170 | Eco del Fénix Caído (700) | Randall Flagg (1400) | Final del juego |

---

## 2. Invariantes verificados

- **Legibilidad previa (`windup`):** todo ataque (o primer paso de combo) tiene `windup_beats >= 0.35` beats.
- **Ventana de castigo (`recover`):** todo ataque (o cierre de combo) deja al menos `recover_beats >= 0.50` beats.
- **Acto I seguro:** ningún común del Acto I supera `20.0` de daño por impacto.
- **Progresión de jefes:** en los 6 actos, `HP(Jefe) > HP(Minijefe) > HP(Común)` y `HP(Randall Flagg) > HP(Krampus)`.
- **Densidad por acto:** cada acto cuenta con 4 comunes (cubriendo cuerpo a cuerpo rápido, pesado, distancia y volador/embestidor), 1 minijefe y 1 jefe.
