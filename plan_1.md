# Plan de la cuarta iteración

## 1. Arquitectura de transición

**Nuevo autoload `SceneManager`** (`scripts/scene_manager.gd`, registrado en `project.godot`):

```gdscript
class_name SceneManagerData
extends Node

var return_position: Vector2
var current_scene_path: String = "res://scenes/world.tscn"
var pending_spawn: Vector2
var has_pending_spawn: bool = false
var is_transitioning: bool = false
```

- `enter_house(target_scene, return_pos, entry_pos)`: guarda `return_position`, prepara `pending_spawn` y cambia de escena con `call_deferred("change_scene_to_file", ...)`.
- `exit_interior()`: usa `return_position` como spawn y vuelve a `World.tscn`.
- `has_pending_spawn` evita que la carga automática del guardado pise la posición de retorno.
- Un bloqueo temporal evita que la puerta se active dos veces seguidas.

**Flujo:**

- Entrar a una casa: `return_position = puerta.global_position + spawn_offset` (queda delante de esa puerta).
- Salir de la casa: se usa exactamente ese `return_position`.
- Al cambiar de escena no se recarga la partida; solo se aplica `pending_spawn`.

## 2. Puerta reutilizable

**`scenes/door_trigger.tscn` + `scripts/door_trigger.gd`**, `Area2D` con:

```gdscript
@export var target_scene: String
@export var spawn_offset: Vector2
@export var is_exit: bool = false
@export var prompt_text: String = "Entrar"
```

- Detecta al jugador mediante `body_entered`/`body_exited`.
- Muestra un `Label` con `[Enter] Entrar` y solo transiciona al pulsar `ui_accept`.
- Ignora `echo`, pausa, diálogo abierto y transiciones en curso.
- `is_exit = true` hace que use `SceneManager.return_position`; si es `false`, registra la posición de retorno de esa puerta exterior.

He elegido **Enter para entrar** en lugar de transición automática para evitar bucles al aparecer junto a la puerta y mantener coherencia con los NPC.

## 3. Exterior (`World.tscn`)

Añadir tres casas placeholder, cada una con:

- `StaticBody2D` + `ColorRect` de distinto color.
- Paredes con `CollisionShape2D`.
- Etiqueta “Casa 1/2/3”.
- Un `DoorTrigger` en la fachada inferior.

Posiciones propuestas, evitando obstáculos y el NPC actual:

| Casa | Cuerpo aproximado | Puerta | Retorno |
|---|---|---|---|
| Casa 1 | (220, 260)–(460, 420) | (340, 430) | (340, 480) |
| Casa 2 | (1100, 220)–(1340, 380) | (1220, 390) | (1220, 440) |
| Casa 3 | (2000, 300)–(2240, 460) | (2120, 470) | (2120, 520) |

`World.gd` seguirá gestionando pausa, diálogos y combate. Se le añadirá:

- Colocación del jugador con `pending_spawn` si viene de una transición.
- Eliminación de enemigos ya derrotados.
- Carga del guardado solo en el primer arranque de la sesión.

## 4. Interiores

**Script compartido `scripts/interior_scene.gd`** (`class_name InteriorScene`) con exports:

```gdscript
@export var zone_name: String
@export var entry_position: Vector2
@export var room_size: Vector2
```

Responsabilidades:

- Configurar cámara del jugador al `Rect2` de la habitación.
- Registrar contexto en `GameState` sin reiniciar HP, inventario ni equipo.
- Conectar `PauseMenu`, `DialogUI`, NPCs y puertas de salida.
- Bloquear movimiento durante pausa/diálogo.

**Escenas:**

- **`House1.tscn`**: 640×480, suelo, paredes, mesa/cama decorativa, sin NPC.
- **`House2.tscn`**: 640×480, un NPC con diálogo lineal o con opciones.
- **`House3.tscn`**: 800×600, dos NPCs en posiciones distintas, cada uno con su propio diálogo y `DialogOption`.

Cada interior incluye:

- `Player` (misma escena, cámara limitada).
- `DialogUI`.
- `PauseMenu`.
- `ExitTrigger` en la puerta/alfombra inferior, apuntando a `World.tscn`.
- Punto de aparición justo por encima de la puerta, fuera del `Area2D` para evitar reactivación inmediata.

## 5. Persistencia y menú de pausa

**`GameState`**:

- `setup()` dejará de reemplazar `player_data` si ya existe, para conservar HP entre escenas.
- Nuevo `set_scene_context(scene_path, zone_name, map_rect)`.
- `current_scene_path` para guardar.
- `defeated_enemies: Dictionary` para conservar enemigos derrotados.

**`EnemyOverworld`**:

- Nuevo `@export var enemy_id: String`.
- Al ganar, `World` registra el ID en `GameState`.
- Al volver al mundo, los enemigos derrotados no se instancian o se eliminan.

**`SaveSystem` formato v2**:

```json
{
  "version": 2,
  "scene_path": "res://scenes/house2.tscn",
  "zone_name": "Casa 2",
  "return_position": {"x": 1220, "y": 440},
  "player": { "position": {"x": 320, "y": 300}, "hp": 70 },
  "inventory": [],
  "defeated_enemies": []
}
```

- Mantendrá compatibilidad con guardados v1 (se tratan como `World.tscn`).
- Si se guarda dentro de una casa y se relanza el juego, `World.tscn` detecta la escena guardada y redirige al interior.
- `return_position` guardado permite salir de la casa a la puerta correcta.

**Pausa dentro de casas**:

- Cada interior instancia su `PauseMenu`.
- El minimapa usará el `map_rect` de la habitación y mostrará el nombre de la zona interior.
- El guardado registrará escena, posición, HP, inventario, enemigos derrotados y punto de retorno.

## 6. Archivos previstos

**Nuevos:**

- `scripts/scene_manager.gd`
- `scripts/door_trigger.gd`
- `scenes/door_trigger.tscn`
- `scripts/interior_scene.gd`
- `scenes/house1.tscn`
- `scenes/house2.tscn`
- `scenes/house3.tscn`

**Modificados:**

- `project.godot`
- `scripts/game_state.gd`
- `scripts/save_system.gd`
- `scripts/world.gd`
- `scripts/enemy_overworld.gd`
- `scenes/world.tscn`
- Posiblemente `scripts/pause_menu.gd` para etiqueta de interior.

## 7. Pruebas que ejecutaré

1. Entrar y salir de cada casa; verificar retorno exacto a su puerta.
2. Comprobar paredes, límites de cámara y ausencia de bucles en las puertas.
3. Hablar con el NPC de Casa 2 y con los dos de Casa 3.
4. Abrir pausa dentro de cada casa; movimiento bloqueado y minimapa interior.
5. Usar poción, entrar/salir y verificar HP e inventario intactos.
6. Derrotar al Slime, entrar/salir y comprobar que sigue derrotado.
7. Guardar dentro de Casa 2, cerrar, relanzar y verificar escena, posición, HP e inventario.
8. Salir de esa partida guardada y comprobar que aparece frente a la puerta correcta.
9. Validar con Godot 4.7.2 headless: errores de parseo y smoke test de transiciones.

### Decisión pendiente

He optado por entrada con `ui_accept` y nombres de zona “Casa 1”, “Casa 2: Hogar de Mira” y “Casa 3: Taller de Bruno”. Si prefieres entrada automática al pisar la puerta, cámbialo antes de implementar.
