# Reporte de perfilado de rendimiento — Fénix: Réquiem (F6-02)

**Fecha:** 2026-12-05  
**Escena de estrés:** `tests/performance_stress_test.tscn` (`PERF_STRESS_OK`)  
**Presupuesto objetivo:** `< 16.6 ms` por frame (60 FPS)

---

## 1. Escenario probado

- **Enemigos simultáneos:** 32 instancias repartidas entre `ChargerEnemy`, `MeleeEnemy`, `RangedEnemy`, `HeavyEnemy` y `FlyingEnemy`, instanciadas mediante `EnemyFactory` con recursos `.tres` compartidos.
- **Proyectiles:** 16 proyectiles activos adquiridos desde `ProjectilePool` y actualizados junto con la IA durante 60 pasos de simulación a `1/60 s`.
- **Reutilización de pool:** liberación y readquisición verificada tras el ciclo de estrés (`ProjectilePool.release` / `acquire`).

---

## 2. Resultados medidos (headless, Godot 4.7.2)

| Métrica | Valor medido | Presupuesto | Estado |
|---|---|---|---|
| Promedio de simulación por frame (`_think` + proyectiles) | `0.045 ms` | `< 16.6 ms` | OK |
| Pico máximo observado | `0.065 ms` | `< 16.6 ms` | OK |
| Fugas al liberar | `0` instancias filtradas | `0` | OK |

---

## 3. Prácticas activas en el núcleo

- Definiciones `.tres` compartidas entre todas las instancias (sin duplicación por enemigo).
- `ProjectilePool` con capacidad máxima de `48` instancias por clave para evitar asignaciones por disparo.
- Hitboxes desactivadas fuera de la ventana `ACTIVE` de `AttackBase`.
