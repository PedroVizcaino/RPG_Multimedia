# Plan de la sexta iteración

**Objetivo:** ampliar el mundo exterior de una sola zona a **tres zonas exteriores conectadas** (Valle Central, Zona Norte y Zona Este), manteniendo los placeholders visuales actuales, los autoloads `GameState` y `SceneManager`, y las convenciones descritas en `estado actual del juego.md`.

**Estado:** implementado y validado en Godot 4.7.2 headless.

**Alcance:** este documento recoge el diseño de la sexta iteración y su estado de ejecución.

---

## 1. Decisiones de arquitectura

### 1.1 Un script base para los tres exteriores

`world.gd` está acoplado a un único mapa (`SCENE_PATH`, `ZONE_NAME`, `$NPC`, `$EnemyOverworld`). Duplicarlo para Norte y Este sería el principal foco de deuda.

Propuesta:

- Nuevo `scripts/exterior_scene.gd` con `class_name ExteriorScene`: contiene toda la lógica común (cámara, contexto de zona, restauración de partida, puertas, props, NPCs, enemigos, combate, pausa y diálogos).
- `scripts/world.gd` se reduce a `class_name World extends ExteriorScene`, conservando el `class_name` existente y el script actual de `world.tscn`.
- `north_zone.tscn` y `east_zone.tscn` usan directamente `exterior_scene.gd`.
- `world.tscn` añade `zone_name = "Ruta Inicial"` y `default_spawn = (260, 900)` como exports.

Con esto se mantienen los `class_name`, la API de escenas y la convención de no duplicar lógica.

### 1.2 Reutilizar `DoorTrigger` para los pasos entre mapas

Ampliar `DoorTrigger` con dos exports nuevos, sin cambiar su señal:

```gdscript
@export var is_map_portal: bool = false
@export var portal_spawn: Vector2 = Vector2.ZERO
```

- Los pasos se activan con `[Enter] Viajar a ...`, igual que puertas, camas y cofres. Evita bucles y respeta la convención actual.
- `portal_spawn` es la posición absoluta de aparición en el mapa destino, calculada para quedar **fuera del `Area2D` del paso de retorno** (el área mide 88×40; el jugador 48×48).
- El listener del exterior consulta `door.is_map_portal` y `door.portal_spawn`; no hay que tocar la firma de `interaction_requested`.

### 1.3 `last_exterior_scene` vive en `SceneManager`

Es una responsabilidad de navegación, no del estado de partida:

- `SceneManager.last_exterior_scene` (por defecto `world.tscn`).
- `enter_house(target, return_position, exterior_scene)` lo actualiza al entrar en cualquier casa.
- `exit_interior()` pasa a resolver el destino con `last_exterior_scene`, no con `world.tscn`.
- `travel_to_exterior(target, spawn)` cambia de exterior y actualiza `last_exterior_scene`.
- `notify_scene_ready()` lo actualiza si la escena cargada es un exterior conocido.

Para las casas actuales, sus `ExitDoor.target_scene = world.tscn` deja de usarse en la práctica; en la implementación se ignorará ese valor para salidas y se eliminará de los `.tscn` para evitar ambigüedad.

### 1.4 `is_interior` deja de derivarse de `world.tscn`

Hoy `GameState` hace `is_interior = current_scene_path != WORLD_SCENE_PATH`. Eso marcaría Norte y Este como interiores. Cambio propuesto:

- `GameState.set_scene_context(scene_path, zone_name, map_rect, interior: bool = false)`.
- Exteriores llaman con `false`; interiores con `true`.
- `apply_save_data()` determina el valor con una lista central `SceneManager.EXTERIOR_SCENES = [world, north_zone, east_zone]` y un helper `is_exterior_scene(path)`.
- Al añadir un exterior futuro habrá que registrar su ruta en esa constante (se documentará en `estado actual del juego.md`).

---

## 2. Distribución de mapas y coordenadas

### 2.1 Valle Central — `world.tscn` (2400×1800, sin cambios de tamaño)

Se conserva todo. Se añade un nodo `Portals`:

| Nodo | Posición | Destino | `portal_spawn` | Prompt |
|---|---|---|---|---|
| `PortalNorth` | `(1200, 90)` | `north_zone.tscn` | `(900, 1210)` | “Viajar a la Zona Norte” |
| `PortalEast` | `(2310, 900)` | `east_zone.tscn` | `(170, 700)` | “Viajar a la Zona Este” |

Comprobación de accesibilidad: el muro superior ocupa `y 0–40` y el jugador mide 48×48, así que puede alcanzar `y ≥ 64`; el portal en `y = 90` es accesible. El muro derecho ocupa `x 2360–2400`; el portal en `x = 2310` es accesible. Los spawns de retorno quedan fuera de las áreas (márgenes de 36–70 px).

### 2.2 Zona Norte — `north_zone.tscn` (1800×1400)

Temática: bosque/montaña, tonos verde pizarra y marrones.

| Elemento | Posición |
|---|---|
| `Ground` | `0,0 → 1800,1400`, color `(0.20, 0.30, 0.26)` |
| Muros | superior/inferior de 1800×40, laterales de 40×1400 |
| `PortalSouth` | `(900, 1300)` → `world.tscn`, `portal_spawn = (1200, 160)` |
| `Player` / `default_spawn` | `(900, 1200)` |
| `NorthHouse1` (cuerpo) | `(500, 320)` |
| `DoorNorthHouse1` | `(500, 410)` → `north_house1.tscn`, `spawn_offset = (0, 50)` |
| `EnemyOverworld` | `(1350, 800)`, `enemy_id = "north_enemy_1"` |
| Detalles | franjas de montaña, pinos placeholder, sendero vertical |

### 2.3 Zona Este — `east_zone.tscn` (2000×1400)

Temática: costa/pradera, tonos azul verdoso y arena.

| Elemento | Posición |
|---|---|
| `Ground` | `0,0 → 2000,1400`, color `(0.24, 0.38, 0.34)` |
| Muros | superior/inferior de 2000×40, laterales de 40×1400 |
| `PortalWest` | `(90, 700)` → `world.tscn`, `portal_spawn = (2230, 900)` |
| `Player` / `default_spawn` | `(200, 700)` |
| `EastHouse1` (cuerpo) | `(500, 400)` |
| `DoorEastHouse1` | `(500, 490)` → `east_house1.tscn` |
| `EastHouse2` (cuerpo) | `(1250, 350)` |
| `DoorEastHouse2` | `(1250, 440)` → `east_house2.tscn` |
| `EnemyOverworld` | `(1600, 950)`, `enemy_id = "east_enemy_1"` |
| Detalles | franja de costa, playas, praderas |

### 2.4 Interiores nuevos

Los tres usan `interior_scene.gd`, 640×480, `entry_position = (320, 380)` y `ExitDoor` en `(320, 440)` con `is_exit = true` y **sin** `target_scene`.

| Escena | `zone_name` | NPC | Diálogo |
|---|---|---|---|
| `north_house1.tscn` | “Casa del Norte” | Iara, guardiana del bosque | 2–3 opciones sobre la montaña y el enemigo ígneo |
| `east_house1.tscn` | “Casa de la Costa” | Luma, pescadora | opciones sobre la costa y el espíritu de agua |
| `east_house2.tscn` | “Casa del Faro” | Tavi, farero | opciones sobre rutas y consejos de combate |

Cada NPC tendrá diálogo propio con `DialogOption` y opciones reales, siguiendo `house2.tscn`.

---

## 3. Enemigos nuevos

Recursos nuevos, basados en `enemy_battler.tres`:

| Recurso | Nombre | Tipo | HP | Ataque | Defensa | Ataques |
|---|---|---|---|---|---|---|
| `resources/enemy_battler_north.tres` | Golem de Brasas | Fuego (0) | 95 | 16 | 10 | `attack_fuego`, `attack_electrico` |
| `resources/enemy_battler_east.tres` | Espíritu de la Marea | Agua (1) | 100 | 15 | 11 | `attack_agua`, `attack_electrico` |

IDs únicos: `north_enemy_1`, `east_enemy_1`. El `Slime Botánico` conserva `slime_botanico_1`. La persistencia ya es global en `GameState.defeated_enemies`; el script base eliminará los enemigos derrotados de cada mapa al cargar.

---

## 4. Cambios técnicos por archivo

### `scripts/scene_manager.gd`

- Constantes `NORTH_ZONE_SCENE`, `EAST_ZONE_SCENE`, `EXTERIOR_SCENES`, `DEFAULT_EXTERIOR_SPAWNS`.
- `var last_exterior_scene: String = WORLD_SCENE`.
- `enter_house(target, return_position, exterior_scene := "")`.
- `exit_interior(target := "")` → usa `last_exterior_scene` y su spawn por defecto si no hay retorno guardado.
- `travel_to_exterior(target, spawn_position)`.
- `get_last_exterior_scene()` / `set_last_exterior_scene(path)`.
- `is_exterior_scene(path)`.
- `notify_scene_ready()` actualiza `last_exterior_scene` si la escena es exterior.
- `reset_for_new_game()` vuelve a `world.tscn`.

### `scripts/save_system.gd`

- `SAVE_VERSION = 4`.
- `save_game(...)` añade `last_exterior_scene: String`.
- `load_game()` valida el campo si existe (tipo String); si falta, no invalida (compatibilidad v1–v3).
- Esquema:

```json
{
  "version": 4,
  "scene_path": "res://scenes/north_house1.tscn",
  "zone_name": "Casa del Norte",
  "last_exterior_scene": "res://scenes/north_zone.tscn",
  "return_position": { "x": 500, "y": 460 },
  "player": { "position": { "x": 320, "y": 300 }, "hp": 70 },
  "inventory": [],
  "defeated_enemies": ["north_enemy_1"],
  "opened_chests": []
}
```

### `scripts/game_state.gd`

- `set_scene_context(..., interior: bool = false)`.
- `setup()` conserva el `is_interior` previo al llamar internamente.
- `apply_save_data()` lee `last_exterior_scene` (por defecto `world.tscn`) y lo aplica a `SceneManager`; calcula `is_interior` con `SceneManager.is_exterior_scene`.
- `save_game()` envía `SceneManager.last_exterior_scene`.
- `reset_for_new_game()` deja `last_exterior_scene` en `world.tscn`.

### `scripts/world.gd` + `scripts/exterior_scene.gd`

- Recolección recursiva de `NPC`, `EnemyOverworld`, `DoorTrigger` e `InteractableProp`.
- Conexión de todos los NPCs y enemigos (no solo `$NPC`/`$EnemyOverworld`).
- Eliminación recursiva de enemigos derrotados.
- `_on_door_interaction_requested`: portal → `travel_to_exterior`; casa → `enter_house(..., scene_path)`.
- Restauración de sesión generalizada para cualquier escena guardada (exterior o interior).
- Bloqueo de todos los interactuables durante pausa, diálogo y combate.
- Game Over igual que ahora (sin restaurar HP).

### `scripts/interior_scene.gd`

- La salida llama a `SceneManager.exit_interior()` sin destino fijo.
- `set_scene_context(..., true)`.

### `scripts/pause_menu.gd`

- El minimapa deja de asumir solo `world.tscn`: `_draw_exterior_minimap()` con acentos por zona (valle, montaña, costa), manteniendo el marcador y el tamaño `Rect2` de `GameState`.
- El nombre de zona ya sale de `GameState.zone_name`.
- No se toca la estructura de pestañas.

### Escenas

- `scenes/world.tscn`: `Portals` con `PortalNorth` y `PortalEast`; exports del root.
- Nuevas: `north_zone.tscn`, `east_zone.tscn`, `north_house1.tscn`, `east_house1.tscn`, `east_house2.tscn`.
- `house1/2/3.tscn`: quitar `target_scene` del `ExitDoor` (la salida la decide `SceneManager`).

### Documentación

- `estado actual del juego.md`: resumen, lista de escenas/recursos, diagrama de flujo, sección de los 3 exteriores, tabla de interiores, guardado v4, controles (viajar), validación, limitaciones, inventario de archivos y guías “al añadir un exterior / portal / enemigo”.

---

## 5. Pruebas previstas

1. `flatpak run org.godotengine.Godot --headless --path /home/pedro/rpg-multimedia --editor --quit` sin errores.
2. Ejecución headless sin errores de script.
3. Smoke test temporal (se elimina después):
   - Nueva partida → `world.tscn`; zona “Ruta Inicial”; cámara 2400×1800.
   - `PortalNorth` → `north_zone.tscn`, zona “Zona Norte”, cámara 1800×1400, spawn en `(900, 1210)` fuera del área del `PortalSouth`.
   - `PortalSouth` → `world.tscn`, spawn en `(1200, 160)`.
   - `PortalEast` → `east_zone.tscn`, cámara 2000×1400; `PortalWest` → `world.tscn`.
   - Entrar en `north_house1` desde Norte y salir → vuelve a `north_zone.tscn` frente a la puerta, no a `world.tscn`.
   - Entrar/salir de `east_house1` y `east_house2` → vuelve a `east_zone.tscn`.
   - Derrotar `north_enemy_1`; guardar/cargar; el enemigo no reaparece.
   - Guardar dentro de `north_house1`: JSON v4 con `last_exterior_scene = north_zone.tscn`; **Continuar** redirige a la casa y al salir vuelve a Norte.
   - Guardar dentro de una casa del Este: mismo flujo con `east_zone.tscn`.
   - Guardar en `north_zone`/`east_zone` y continuar: restaura escena y posición.
   - Guardado v3 antiguo (casa del valle): `last_exterior_scene` por defecto `world.tscn`; al salir vuelve al valle.
   - Pausa en cada zona: nombre correcto, minimapa no marcado como interior.
   - Comprobar que el combatiente compartido sigue siendo `GameState.player_data`.
4. Limpiar archivos temporales y `savegame.save`.

Riesgos que cubre el diseño:

- **Retorno a exterior equivocado:** `last_exterior_scene` en `SceneManager` + guardado v4; fallback a `world.tscn` para v1–v3.
- **`is_interior` incorrecto en Norte/Este:** lista explícita de exteriores.
- **Spawn dentro del portal de retorno:** `portal_spawn` explícito y guardia de 300 ms ya existente.
- **Enemigos duplicados o persistentes mal:** IDs únicos y recolección recursiva.
- **Cámara/zona desajustadas:** límites derivados del `Ground` de cada escena y contexto actualizado en `_ready`.
- **Carga de partida guardada en casa del Norte:** `apply_save_data` fija `last_exterior_scene` antes de redirigir; `world.tscn` no notifica escena si hay redirección.

---

## 6. Archivos previstos

### Nuevos

```text
scripts/exterior_scene.gd
scenes/north_zone.tscn
scenes/east_zone.tscn
scenes/north_house1.tscn
scenes/east_house1.tscn
scenes/east_house2.tscn
resources/enemy_battler_north.tres
resources/enemy_battler_east.tres
```

### Modificados

```text
scripts/world.gd
scripts/scene_manager.gd
scripts/game_state.gd
scripts/save_system.gd
scripts/interior_scene.gd
scripts/pause_menu.gd
scripts/door_trigger.gd
scenes/world.tscn
scenes/house1.tscn
scenes/house2.tscn
scenes/house3.tscn
estado actual del juego.md
```

---

## 7. Decisiones a confirmar

Todas las decisiones se confirmaron con la opción recomendada:

1. **Viaje con `[Enter] Viajar a...`** en los portales (recomendado) en lugar de automático al pisar el área.
2. **Script base `ExteriorScene` + `World` como subclase fina** (recomendado), en lugar de renombrar `world.gd` y romper el `class_name` existente.
3. **Enemigos:** Norte = Fuego (“Golem de Brasas”), Este = Agua (“Espíritu de la Marea”), con los stats propuestos.
4. **Sin cofres ni camas nuevas** en Norte/Este: el encargo solo pide casas, NPCs y enemigos; se deja fuera para no ampliar el alcance.
5. **Tamaños y coordenadas** de las tablas anteriores (Norte 1800×1400, Este 2000×1400).

---

## 8. Estado de ejecución

Implementado:

- Tres exteriores conectados y seis interiores.
- `ExteriorScene` como base común; `World` como subclase fina.
- `SceneManager` con `last_exterior_scene`, `travel_to_exterior()`, `exit_interior()` resuelto por exterior y `EXTERIOR_SCENES`.
- Guardado v4 con `last_exterior_scene` y compatibilidad v1–v3.
- Portales con `[Enter]`, `is_map_portal` y `portal_spawn`.
- Enemigos nuevos con persistencia global.
- Minimapa por zona en el menú de pausa.
- Documentación actualizada en `estado actual del juego.md`.

Desviaciones respecto al diseño inicial:

- Se añadió un parámetro `force` a `SceneManager.start_transition()` para permitir la redirección al cargar una partida desde la escena actual; sin él, la guardia contra transiciones simultáneas bloqueaba la redirección.
- En `ExteriorScene._ready()` el spawn pendiente se consume antes de restaurar la sesión, para que una partida guardada en el mismo exterior no quede sobrescrita por el spawn por defecto.

Validación:

- `--editor --quit` sin errores.
- Smoke test temporal de 69 comprobaciones con 0 fallos, incluyendo portales, seis casas, guardado v4, compatibilidad v3 y persistencia de enemigos.
- Archivos temporales y `savegame.save` eliminados después de la prueba.
