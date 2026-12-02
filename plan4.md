# Plan de la séptima iteración

**Objetivo:** introducir una progresión visible para el héroe (nivel, experiencia y estadísticas de Vida/Ataque/Defensa), integrarla en el combate, el menú de pausa y el guardado, y garantizar que Nueva Partida reinicia la progresión.

**Estado:** implementado y validado en Godot 4.7.2 headless.

**Alcance:** este documento recoge el diseño de la séptima iteración y su estado de ejecución.

---

## 1. Decisiones de arquitectura

### 1.1 `BattlerData` como fuente de verdad

La progresión vive en el propio recurso de combatiente, no en un sistema paralelo:

- `level`, `current_exp`, `exp_to_next_level`, `max_hp`, `attack` y `defense` se añaden a `BattlerData`.
- `exp_reward` define la recompensa de EXP de cada enemigo.
- `gain_exp()` centraliza la subida de nivel y emite `stats_changed` para que la interfaz se actualice.
- El héroe y los enemigos comparten el mismo tipo de recurso, pero solo el héroe acumula EXP.

Así, el combate, el menú, el guardado y una futura tienda o pantalla de personaje leen y escriben los mismos campos.

### 1.2 Una sola instancia compartida de `player_battler.tres`

`ExteriorScene` pasa a combate el recurso exportado `player_battler_data`, que debe seguir siendo **la misma instancia** que `GameState.player_data`. Duplicar el recurso para resetear estadísticas rompería esa identidad.

Para poder reiniciar la progresión sin duplicar:

- `GameState._ready()` captura una instantánea de los valores base de `PLAYER_BATTLER` **antes** de cualquier mutación.
- `_apply_base_stats()` restaura esos valores sobre la instancia compartida.
- `reset_for_new_game()` aplica la instantánea y cura al máximo.

### 1.3 Guardado v5 compatible hacia atrás

La progresión se guarda dentro del bloque `player` ya existente, junto a `position` y `hp`:

```text
level, current_exp, exp_to_next_level, max_hp, attack, defense
```

- `SAVE_VERSION` pasa de 4 a 5.
- Los guardados v1–v4 se siguen aceptando.
- Si un guardado antiguo no trae los campos nuevos, se usan los valores base de `player_battler.tres`.

No se crea un segundo bloque de estadísticas para evitar duplicar datos y mantener la compatibilidad de lectura.

### 1.4 Sincronización tras subir de nivel en combate

`BattleScene` mantiene una copia local `_player_hp` y la vuelca al combatiente al pulsar **Volver al mapa**. Si `gain_exp()` cura al máximo pero `_player_hp` conserva el valor anterior, la vuelta al mapa deshace la curación.

Por eso, tras otorgar la EXP, el combate sincroniza:

- `_player_hp = player_data.get_current_hp()`.
- El máximo de la barra de HP.
- La etiqueta y el valor actual de HP.

---

## 2. Reglas de progresión

### 2.1 Campos nuevos de `BattlerData`

| Campo | Valor inicial del héroe | Uso |
|---|---|---|
| `level` | 1 | Nivel visible en perfil y equipo. |
| `current_exp` | 0 | EXP acumulada dentro del nivel actual. |
| `exp_to_next_level` | 50 | EXP necesaria para el siguiente nivel. |
| `exp_reward` | 40 | EXP que otorga un enemigo al ser derrotado. |
| `max_hp` | 100 | Vida máxima; sube +15 por nivel. |
| `attack` | 16 | Ataque; sube +3 por nivel. |
| `defense` | 10 | Defensa; sube +2 por nivel. |

### 2.2 Fórmulas

```gdscript
func get_remaining_exp() -> int:
    return maxi(0, exp_to_next_level - current_exp)
```

`gain_exp(amount)`:

1. Ignora cantidades `<= 0` y devuelve `false`.
2. Suma la EXP.
3. Mientras `current_exp >= exp_to_next_level`:
   - Resta el requisito actual y conserva el exceso.
   - `level += 1`.
   - `exp_to_next_level = maxi(1, roundi(exp_to_next_level * 1.5))`.
   - `max_hp += 15`, `attack += 3`, `defense += 2`.
4. Si hubo al menos una subida, cura al máximo (`current_hp = max_hp`).
5. Emite `stats_changed`.
6. Devuelve `true` si subió al menos un nivel.

El bucle `while` permite que una sola recompensa provoque varias subidas de nivel.

### 2.3 Recompensas de EXP

| Enemigo | Recurso | EXP |
|---|---|---|
| Slime Botánico | `enemy_battler.tres` | 40 |
| Golem de Brasas | `enemy_battler_north.tres` | 60 |
| Espíritu de la Marea | `enemy_battler_east.tres` | 70 |

---

## 3. Cambios por archivo

### `scripts/battler_data.gd`

- Añade `level`, `current_exp`, `exp_to_next_level` y `exp_reward`.
- Añade `get_remaining_exp()` y `gain_exp()`.
- Mantiene `get_current_hp()`, `set_current_hp()` y `reset_hp()`.
- Emite `stats_changed` tras ganar EXP y tras cambios de HP.

### Recursos de enemigos

- `resources/enemy_battler.tres`: `exp_reward = 40`.
- `resources/enemy_battler_north.tres`: `exp_reward = 60`.
- `resources/enemy_battler_east.tres`: `exp_reward = 70`.

### `scripts/battle_scene.gd`

- `_enter_win_state()` obtiene la `exp_reward` del enemigo y llama a `player_data.gain_exp()`.
- El mensaje de victoria muestra la EXP ganada.
- Si hubo subida de nivel, añade el nivel nuevo y las mejoras reales de Vida, Ataque y Defensa.
- Sincroniza `_player_hp`, el máximo de la barra y la interfaz de HP tras la posible curación.
- La derrota sigue sin restaurar HP.

### `scenes/pause_menu.tscn`

- Añade `ExpBar`, `ExpLabel` y `StatsPanel` con `StatsHpLabel`, `StatsAtkLabel` y `StatsDefLabel` al perfil izquierdo.
- Reduce el retrato de 190 a 120 px y el espaciado del `ProfileVBox` para que el bloque quepa sin recortes.

### `scripts/pause_menu.gd`

- `_update_profile()` rellena nombre, nivel, tipo, HP, EXP y estadísticas.
- La etiqueta de EXP usa el formato `EXP: 35 / 50 (Faltan 15)`.
- La pestaña **Equipo** muestra por miembro:
  - Nombre, nivel y tipo.
  - Vida, Ataque y Defensa.
  - Barra de HP y etiqueta textual.
  - Etiqueta y barra de EXP hasta el siguiente nivel.

### `scripts/save_system.gd`

- `SAVE_VERSION = 5`.
- `save_game()` recibe `player_stats: Dictionary`.
- El bloque `player` serializa `hp`, `position` y los seis campos de progresión.
- `load_game()` mantiene la validación existente y no invalida guardados antiguos por campos ausentes.

### `scripts/game_state.gd`

- Captura `_base_stats` en `_ready()` desde `PLAYER_BATTLER`.
- `reset_for_new_game()` restaura nivel 1, 0 EXP, requisito 50, HP 100, ataque 16 y defensa 10, y cura al máximo.
- `save_game()` construye el diccionario de estadísticas del héroe.
- `apply_save_data()` aplica los campos guardados y usa `_base_stats` como fallback para v1–v4.
- Mantiene la instancia compartida entre `GameState.player_data` y el combatiente que recibe la escena exterior.

---

## 4. Interfaz

### Perfil del menú de pausa

De arriba abajo:

1. Título del perfil.
2. Retrato.
3. Nombre.
4. Nivel.
5. Tipo.
6. Barra de HP.
7. HP textual.
8. Barra de EXP.
9. Etiqueta `EXP: actual / requisito (Faltan restante)`.
10. Bloque **Vida / Ataque / Defensa**.
11. Ayuda y resto del menú.

### Pestaña Equipo

Cada miembro muestra una tarjeta con retrato, nombre, nivel, tipo, Vida, Ataque, Defensa, barra de HP y progreso de EXP. La estructura sigue soportando hasta seis miembros aunque hoy solo exista el Héroe.

---

## 5. Guardado v5

Esquema resultante:

```json
{
  "version": 5,
  "scene_path": "res://scenes/north_house1.tscn",
  "zone_name": "Casa del Norte",
  "last_exterior_scene": "res://scenes/north_zone.tscn",
  "return_position": { "x": 500, "y": 460 },
  "player": {
    "position": { "x": 320, "y": 300 },
    "hp": 70,
    "level": 2,
    "current_exp": 35,
    "exp_to_next_level": 75,
    "max_hp": 115,
    "attack": 19,
    "defense": 12
  },
  "inventory": [],
  "defeated_enemies": ["north_enemy_1"],
  "opened_chests": ["world_chest_pocion"]
}
```

Compatibilidad:

- v1–v4 sin `last_exterior_scene` → `world.tscn`.
- v1–v4 sin campos de progresión → valores base de `player_battler.tres`.
- v1–v4 sin `opened_chests` → lista vacía.

---

## 6. Nueva Partida

`GameState.reset_for_new_game()` debe dejar al héroe en el estado inicial exacto:

- Nivel 1.
- 0 EXP.
- Requisito de 50 EXP.
- 100 HP máximos y HP completa.
- Ataque 16.
- Defensa 10.
- Equipo compuesto solo por el Héroe.
- Inventario inicial.
- Enemigos derrotados y cofres abiertos vacíos.

La instantánea de valores base se toma al arrancar `GameState`, antes de que el jugador pueda combatir, para que un combate previo no contamine el reset.

---

## 7. Pruebas previstas

1. `flatpak run org.godotengine.Godot --headless --path /home/pedro/rpg-multimedia --editor --quit` sin errores.
2. Ejecución headless del proyecto sin errores de script.
3. Smoke test temporal (se elimina después):
   - EXP sin subida de nivel y conservación correcta de `current_exp`.
   - Subida de nivel: requisito ×1.5, `+15` Vida, `+3` Ataque, `+2` Defensa y curación completa.
   - Varias subidas de nivel con una sola recompensa.
   - Mensaje de victoria con EXP, nivel nuevo y mejoras.
   - Etiquetas y barras del perfil.
   - Etiquetas y barras de la pestaña Equipo.
   - Guardado v5 con los seis campos nuevos.
   - Lectura de un archivo v4 real mediante `SaveSystem.load_game()`.
   - Carga de un guardado v4 sin estadísticas usando los valores base.
   - `reset_for_new_game()` devuelve al Héroe a nivel 1, 0 EXP, estadísticas base y HP completa.
4. Limpiar archivos temporales y `savegame.save`.

---

## 8. Archivos previstos

### Nuevos

```text
plan4.md
```

No se añaden scripts, escenas ni recursos nuevos: la iteración amplía los existentes.

### Modificados

```text
scripts/battler_data.gd
scripts/battle_scene.gd
scripts/game_state.gd
scripts/pause_menu.gd
scripts/save_system.gd
scenes/pause_menu.tscn
resources/enemy_battler.tres
resources/enemy_battler_north.tres
resources/enemy_battler_east.tres
estado actual del juego.md
```

---

## 9. Decisiones confirmadas

1. **EXP y estadísticas en `BattlerData`** en lugar de un sistema separado.
2. **Recompensas:** Slime 40, Golem 60, Espíritu 70.
3. **Subida de nivel:** requisito ×1.5 redondeado, `+15` Vida, `+3` Ataque, `+2` Defensa y curación completa.
4. **Varias subidas por recompensa:** bucle `while`.
5. **Guardado v5** dentro del bloque `player`, con compatibilidad v1–v4.
6. **Reset de Nueva Partida** sobre la instancia compartida, usando una instantánea de los valores base.
7. **Perfil y Equipo** muestran EXP y estadísticas; el retrato se reduce para que quepa.

---

## 10. Estado de ejecución

Implementado:

- `BattlerData` con nivel, EXP, requisito, recompensa y `gain_exp()`.
- Recompensas de EXP en los tres enemigos.
- EXP y mensajes de subida de nivel en el combate.
- Sincronización de HP tras la curación por subida de nivel.
- Perfil con barra/etiqueta de EXP y bloque de Vida/Ataque/Defensa.
- Pestaña Equipo con Vida, Ataque, Defensa y progreso de EXP.
- Guardado v5 con los seis campos nuevos.
- Compatibilidad de lectura v1–v4 con valores base.
- Reset completo de progresión en Nueva Partida.
- Documentación actualizada en `estado actual del juego.md`.

Desviaciones respecto al diseño inicial:

- El retrato del perfil se redujo finalmente a **120 px** y el espaciado del `ProfileVBox` a **5**, en lugar de los 150/8 iniciales, para que el bloque de EXP y estadísticas cupiera en la altura disponible sin recortes.
- La etiqueta de EXP y la barra de la pestaña Equipo clampan `current_exp` al requisito para evitar valores visualmente fuera de rango si un guardado antiguo o una edición manual dejan datos incoherentes.
- La instantánea de estadísticas base se guarda en `GameState` en lugar de en un recurso duplicado, para conservar la identidad de `player_battler.tres` entre combate y estado global.

Validación real:

- `--headless --editor --quit`: sin errores ni warnings.
- Ejecución headless del proyecto: sin errores de script.
- Smoke test temporal: **63 comprobaciones, 0 fallos**, incluyendo EXP sin subida, subida simple y múltiple, mensaje de combate, etiquetas del perfil y de Equipo, guardado v5, lectura de un v4 real, fallback de estadísticas y reset de Nueva Partida.
- Archivos temporales y `savegame.save` eliminados al terminar.
