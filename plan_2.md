# Plan de la quinta iteración

**Objetivo:** cerrar el ciclo de partida con pantalla de título, game over y objetos interactivos básicos (cama y cofres), manteniendo la arquitectura, autoloads y convenciones descritas en `estado actual del juego.md`.

**Estado:** ✅ **implementado y validado**. Las secciones 1–10 son el diseño original aprobado; la sección 11 recoge el resultado real de la ejecución y las desviaciones respecto al plan.

**Alcance original:** documento de diseño. No modifica código ni datos del juego (el código se implementó en la ejecución posterior).

---

## 1. Ciclo de partida sin nuevos autoloads

Se mantienen `GameState` y `SceneManager` como únicos autoloads. La orquestación del ciclo de partida vive en ellos, igual que las transiciones actuales.

### 1.1 `GameState`

```gdscript
func reset_for_new_game() -> void
func start_new_game() -> void          # resetea y entra a world.tscn
func continue_game() -> bool           # valida el guardado y entra a world.tscn
func reload_last_save() -> bool        # continúa o inicia partida nueva
func go_to_title() -> void
func heal_party_full() -> int          # devuelve la HP total curada
func give_item(item: ItemData) -> bool
func mark_chest_opened(chest_id: String) -> void
func is_chest_opened(chest_id: String) -> bool
func get_opened_chest_ids() -> Array[String]
```

Comportamiento:

- `reset_for_new_game()`:
  - HP al máximo en todo el equipo.
  - Inventario inicial desde los `.tres` (Poción ×3, Superpoción ×1).
  - Equipo solo con el Héroe.
  - `defeated_enemies` y `opened_chests` vacíos.
  - Contexto del mundo (`Ruta Inicial`, 2400×1800).
  - Limpia posición guardada y punto de retorno.
  - `session_started = true` para que `World` no cargue el guardado.
- `start_new_game()` **no toca el archivo de guardado**. La decisión de borrarlo vive en la pantalla de título.
- `continue_game()`:
  - Comprueba `SaveSystem.has_valid_save()`.
  - Pone `session_started = false`.
  - Entra a `world.tscn`; `World._try_restore_session()` carga y redirige a la escena guardada.
- `reload_last_save()`:
  - Con guardado válido → `continue_game()`.
  - Sin guardado válido → `start_new_game()`.
- `go_to_title()`:
  - Desbloquea el árbol (`paused = false`).
  - Resetea el estado de transición y entra a `title_screen.tscn`.

### 1.2 `SceneManager`

```gdscript
const TITLE_SCENE: String = "res://scenes/title_screen.tscn"
const GAME_OVER_SCENE: String = "res://scenes/game_over.tscn"
const WORLD_SCENE: String = "res://scenes/world.tscn"

func reset_for_new_game() -> void
func go_to_title() -> void
func go_to_game_over() -> void
```

- `reset_for_new_game()` limpia `return_position`, `pending_spawn`, `has_pending_spawn` y `is_transitioning`.
- `go_to_title()` y `go_to_game_over()` usan `change_scene_to_file()` con la misma protección que el resto de transiciones.

---

## 2. Pantalla de título

**Nuevos archivos:** `scenes/title_screen.tscn` + `scripts/title_screen.gd`.

**Cambio en `project.godot`:**

```text
run/main_scene="res://scenes/title_screen.tscn"
```

### 2.1 Diseño

- `Control` a pantalla completa con `ui_theme.tres`.
- Fondo oscuro y panel central responsive: `CenterContainer` → `PanelContainer` → `VBoxContainer`.
- Título “RPG Multimedia” y subtítulo (“Un viaje por el valle”).
- Botones:
  - **Nueva Partida**
  - **Continuar** (deshabilitado sin guardado válido)
  - **Salir**
- Estado inferior: “No hay ninguna partida guardada” cuando corresponda.
- `_ready()` fuerza `get_tree().paused = false` y notifica a `SceneManager`.

### 2.2 Nueva Partida con borrado en dos pasos

```text
[Nueva Partida]
   │
   ├─ ¿Existe savegame.save?  (SaveSystem.has_save())
   │     NO  → reset + entrar a world.tscn
   │     SÍ  → Confirmación 1 → Confirmación 2 → borrar → reset + entrar
```

Se usa `has_save()` (existencia del archivo) para el aviso, de modo que un guardado corrupto también pueda eliminarse. `has_valid_save()` se reserva para habilitar **Continuar**.

#### Confirmación 1

```text
┌──────────────────────────────────────────────┐
│  Nueva partida                               │
│                                              │
│  Ya existe una partida guardada. Si empiezas │
│  una nueva, se borrará de forma permanente.  │
│  ¿Deseas borrar tu partida?                  │
│                                              │
│  [ Sí, borrar partida ]   [ Cancelar ]       │
└──────────────────────────────────────────────┘
```

- **Sí, borrar partida** → abre la Confirmación 2. No borra todavía.
- **Cancelar** / `Escape` → cierra sin cambios.
- Foco inicial en **Cancelar**.

#### Confirmación 2

```text
┌──────────────────────────────────────────────┐
│  ¿Estás seguro?                              │
│                                              │
│  Esta acción eliminará tu progreso guardado  │
│  y no se puede deshacer.                     │
│                                              │
│  [ Sí, estoy seguro ]   [ No, volver ]       │
└──────────────────────────────────────────────┘
```

- **Sí, estoy seguro** → ejecuta el borrado y arranca la partida nueva.
- **No, volver** / `Escape` → cierra; el guardado se conserva.
- Foco inicial en **No, volver**.

#### Acción final

1. `SaveSystem.delete_save()`.
   - Si devuelve `false`: muestra “No se pudo borrar la partida guardada. Inténtalo de nuevo.” y **no** inicia partida.
2. `GameState.start_new_game()`.
3. `SceneManager.change_scene_to_file(WORLD_SCENE)`.

Tras un borrado correcto, **Continuar** queda deshabilitado y el estado inferior cambia a “No hay ninguna partida guardada”.

### 2.3 Implementación de los diálogos

Un único panel reutilizable dentro de `title_screen.tscn`:

```gdscript
enum ConfirmStep { NONE, WARNING, FINAL }
var _step: ConfirmStep = ConfirmStep.NONE
```

- El mismo `PanelContainer` cambia título, mensaje, botones y callbacks según `_step`.
- Estilizado con `ui_theme.tres`, igual que la confirmación de salida de `PauseMenu`.
- El panel bloquea los botones del título mientras está visible.
- `ui_cancel` solo cancela el diálogo abierto; en el título sin diálogo no hace nada.

### 2.4 Continuar

- Habilitado solo si `SaveSystem.has_valid_save()` es `true`.
- Al pulsarlo: `GameState.continue_game()`; si falla, muestra “No se pudo cargar la partida guardada” y refresca el estado de los botones.
- La redirección a la casa guardada la sigue resolviendo `World._try_restore_session()`.

### 2.5 Salir

- `get_tree().quit()`.

---

## 3. Game Over

**Nuevos archivos:** `scenes/game_over.tscn` + `scripts/game_over.gd`.

### 3.1 Flujo

```text
Combate perdido
   │
   └─ World libera BattleScene
        └─ SceneManager.go_to_game_over()
             ├─ [ Cargar último guardado ] → GameState.reload_last_save()
             └─ [ Menú Principal ]         → GameState.go_to_title()
```

### 3.2 Cambios en el combate

- `World._on_battle_ended(false)` deja de llamar a `reset_hp()`.
- La HP permanece a 0 hasta cargar una partida o iniciar una nueva.
- `battle_scene.gd` actualiza el texto de derrota: ya no dice “Vuelves al mapa”, sino que el combate se ha perdido.
- La batalla se libera antes de cambiar de escena para no dejar nodos huérfanos.

### 3.3 Pantalla

- `Control` a pantalla completa con `ui_theme.tres`.
- Texto “Has caído…” y subtítulo.
- Botones:
  - **Cargar último guardado**: `GameState.reload_last_save()`.
  - **Menú Principal**: `GameState.go_to_title()`.
- Sin guardado válido, “Cargar último guardado” inicia una partida nueva (así lo define `reload_last_save()`).

---

## 4. Guardado versión 3

### 4.1 `SaveSystem`

- `SAVE_VERSION = 3`.
- Nuevo campo `opened_chests: Array[String]`.
- `has_valid_save() -> bool`: `has_save()` + `load_game()` no vacío.
- Se mantiene compatibilidad con v1 y v2: si falta `opened_chests`, se interpreta como lista vacía.
- `delete_save()` sigue siendo idempotente y devuelve `bool`.

### 4.2 Esquema

```json
{
  "version": 3,
  "scene_path": "res://scenes/house2.tscn",
  "zone_name": "Casa 2: Hogar de Mira",
  "return_position": { "x": 1220, "y": 440 },
  "player": {
    "position": { "x": 320, "y": 300 },
    "hp": 70
  },
  "inventory": [
    {
      "item_id": "pocion",
      "item_name": "Poción",
      "description": "Recupera 30 puntos de vida (HP) del protagonista.",
      "quantity": 1,
      "heal_amount": 30
    }
  ],
  "defeated_enemies": ["slime_botanico_1"],
  "opened_chests": ["world_chest_pocion"]
}
```

- `GameState.save_game()` incluye los cofres abiertos.
- `GameState.apply_save_data()` restaura cofres, enemigos, escena, posición, HP e inventario.
- `reset_for_new_game()` vacía `opened_chests`.

---

## 5. Objetos interactivos

**Nuevos archivos:** `scenes/interactable_prop.tscn` + `scripts/interactable_prop.gd`.

### 5.1 Estructura

```text
InteractableProp (StaticBody2D)
├── Visual
├── Accent
├── NameLabel
├── CollisionShape2D
├── InteractionZone (Area2D)
│   └── CollisionShape2D
└── PromptLabel
```

```gdscript
enum Mode { BED, CHEST }

@export var prop_mode: Mode = Mode.BED
@export var chest_id: String = ""
@export var chest_item: ItemData
@export var display_name: String = "Objeto"

signal interaction_requested(prop: InteractableProp)
```

### 5.2 Comportamiento común

- Detecta al jugador con `body_entered` / `body_exited`.
- Muestra `[Enter] Descansar` o `[Enter] Abrir`.
- Se bloquea durante pausa, diálogo, combate y transición.
- Ignora `echo`.
- Emite `interaction_requested(self)`; `World` e `InteriorScene` lo gestionan con su `DialogUI`.

### 5.3 Cama

- Abre un diálogo de confirmación con `DialogUI`:
  - Texto: “La cama parece cómoda. ¿Quieres descansar hasta recuperarte?”
  - Opciones:
    - **Sí, descansar** → `GameState.heal_party_full()` y mensaje “Has recuperado toda tu energía.”
    - **No, gracias** → cierra sin cambios.
- Sustituye la cama decorativa de `house1.tscn` por una instancia funcional.
- La cama conserva su colisión como mueble.

### 5.4 Cofre

- Si `chest_id` ya está en `GameState.is_chest_opened()`:
  - Prompt “Vacío”.
  - Mensaje “Este cofre ya está vacío”.
- Si está cerrado:
  - `GameState.give_item(chest_item)`.
  - `GameState.mark_chest_opened(chest_id)`.
  - Mensaje “¡Has encontrado [Objeto]!”.
  - Cambia su visual a abierto.
- En `_ready()` consulta `GameState` para reflejar el estado abierto tras cargar.
- Si `chest_id` está vacío, muestra un aviso en consola y no entrega nada (protección de configuración).

### 5.5 Cofres del mundo

| Cofre | `chest_id` | Objeto | Posición propuesta |
|---|---|---|---|
| Cofre 1 | `world_chest_pocion` | Poción | `(600, 780)` |
| Cofre 2 | `world_chest_superpocion` | Superpoción | `(1750, 1050)` |

- Se recolectan recursivamente desde `World`, igual que las puertas.
- Se evita colocarlos sobre caminos, obstáculos, NPC o enemigo.

---

## 6. Menú de pausa

No se añade un sexto botón lateral. La pestaña **Salir** pasa a ofrecer tres acciones:

- **Volver al título** → cierra la pausa y llama a `GameState.go_to_title()`.
- **Sí, salir** → cierra el juego.
- **Seguir jugando** → vuelve al mapa.

Se mantiene el aviso de que los cambios no guardados se perderán, ahora aplicable también al retorno al título.

---

## 7. Integración en `World` e `InteriorScene`

- Recolectar `InteractableProp` de forma recursiva.
- Conectar `interaction_requested`.
- Llamar a `prop.interact(dialog_ui)`.
- Incluir los props en el bloqueo de pausa y diálogo.
- `World` mantiene además el bloqueo de puertas, NPC y enemigo.
- La cama y los cofres se incluyen en el mismo patrón de recolección recursiva que ya usan puertas y NPCs.

---

## 8. Archivos previstos

### Nuevos

```text
scenes/title_screen.tscn
scripts/title_screen.gd
scenes/game_over.tscn
scripts/game_over.gd
scenes/interactable_prop.tscn
scripts/interactable_prop.gd
```

### Modificados

```text
project.godot
scripts/game_state.gd
scripts/scene_manager.gd
scripts/save_system.gd
scripts/world.gd
scripts/interior_scene.gd
scripts/battle_scene.gd
scripts/pause_menu.gd
scenes/world.tscn
scenes/house1.tscn
estado actual del juego.md
```

---

## 9. Pruebas

### 9.1 Validación estática

1. `flatpak run org.godotengine.Godot --headless --path /home/pedro/rpg-multimedia --editor --quit` sin errores de parseo ni recursos.
2. Ejecución headless del proyecto sin errores de script.

### 9.2 Smoke test temporal

- Título sin guardado: **Continuar** deshabilitado.
- **Nueva Partida** sin guardado: entra directamente al mundo con estado inicial.
- Con guardado: **Nueva Partida** abre la Confirmación 1.
- **Cancelar** en la Confirmación 1 conserva `savegame.save`.
- **Sí** en la Confirmación 1 abre la Confirmación 2.
- **No, volver** en la Confirmación 2 conserva el archivo.
- Dos **Sí**: el archivo desaparece y arranca una partida nueva.
- Tras el borrado, **Continuar** queda deshabilitado.
- `Escape` cancela en ambos pasos.
- **Continuar** carga la escena y posición guardadas (mundo o casa).
- Cofre: entrega el objeto, muestra el mensaje y la segunda interacción queda bloqueada.
- Guardado v3 incluye `opened_chests`.
- Recarga: el cofre sigue abierto.
- Cama: HP dañada → descansar → HP al 100 % en todo el equipo.
- Pausa → **Volver al título** → **Continuar** recupera la partida.
- Derrota en combate: no se restaura la HP y aparece Game Over.
- Game Over → **Cargar último guardado** restaura la partida.
- Game Over sin guardado → inicia partida nueva.
- Game Over → **Menú Principal** vuelve al título.
- Los guardados v1 y v2 siguen cargando.
- El Slime derrotado no reaparece tras entrar y salir de una casa.

### 9.3 Validación manual

- Revisar legibilidad y solapamientos de la pantalla de título en varias resoluciones.
- Comprobar el foco de teclado en los dos diálogos de confirmación.
- Verificar que `Escape` no cierra la aplicación desde el título.

---

## 10. Decisiones y riesgos

### Decisiones

- **Nueva Partida borra el guardado anterior**, con confirmación doble y borrado solo tras el segundo “Sí”.
- Si el borrado falla, no se inicia la partida.
- **Continuar** se apoya en la carga automática de `World` para redirigir a la escena guardada.
- La cama sustituye la cama decorativa de `house1.tscn`.
- Los dos cofres del mundo usan Poción y Superpoción.
- El guardado sube a v3 manteniendo lectura de v1 y v2.

### Riesgos

- **Doble confirmación:** mal gestionada puede dejar el panel abierto o los botones del título activos; se cubre con `ConfirmStep` y foco explícito.
- **Borrado fallido:** se trata como error bloqueante para no arrancar con un guardado viejo aún presente.
- **Game Over sin guardado:** inicia partida nueva por diseño; conviene que el texto del botón lo deje claro (“Cargar último guardado” / “Empezar de nuevo” dinámico).
- **Cofres y guardado:** si se guarda antes de abrir un cofre, al recargar debe seguir cerrado; el estado se guarda por `chest_id`.
- **HP a 0:** al no restaurarse automáticamente, cualquier flujo que devuelva al mundo sin cargar ni reiniciar dejaría al jugador sin vida; Game Over es el único camino permitido.

---

## 11. Estado de ejecución

Implementación completada según el diseño, con las siguientes notas:

### 11.1 Archivos entregados

**Nuevos**

```text
scenes/title_screen.tscn
scripts/title_screen.gd
scenes/game_over.tscn
scripts/game_over.gd
scenes/interactable_prop.tscn
scripts/interactable_prop.gd
```

**Modificados**

```text
project.godot
scripts/game_state.gd
scripts/scene_manager.gd
scripts/save_system.gd
scripts/world.gd
scripts/interior_scene.gd
scripts/battle_scene.gd
scripts/pause_menu.gd
scenes/world.tscn
scenes/house1.tscn
estado actual del juego.md
```

### 11.2 Detalles de implementación

- `GameState` expone `reset_for_new_game()`, `start_new_game()`, `continue_game()`, `reload_last_save()`, `go_to_title()`, `heal_party_full()`, `give_item()` y los helpers de cofres (`mark_chest_opened`, `is_chest_opened`, `get_opened_chest_ids`).
- `SceneManager` añade `TITLE_SCENE`, `GAME_OVER_SCENE`, `reset_for_new_game()`, `go_to_title()` y `go_to_game_over()`.
- `SaveSystem`: `SAVE_VERSION = 3`, campo `opened_chests`, `has_valid_save()` y validación de la lista de cofres; `delete_save()` idempotente.
- `title_screen.gd` usa `enum ConfirmStep { NONE, WARNING, FINAL }` con un único panel reutilizable; `has_save()` dispara el aviso de borrado y `has_valid_save()` habilita **Continuar**.
- La cama aplica la curación al seleccionar **Sí, descansar**, mediante una conexión one-shot de `dialog_ui.option_selected` para evitar curas duplicadas.
- `World` e `InteriorScene` recolectan `InteractableProp` recursivamente y los incluyen en el bloqueo de pausa/diálogo/combate.
- `World._on_battle_ended(false)` ya no llama a `reset_hp()`: libera el combate y navega a Game Over con la HP a 0.
- Cofres: `world_chest_pocion` (Poción) en `(600, 780)` y `world_chest_superpocion` (Superpoción) en `(1750, 1050)`. La cama funcional sustituye la decorativa de `house1.tscn` en `(470, 190)`.

### 11.3 Desviaciones respecto al plan

- **Etiqueta dinámica en Game Over:** en lugar de un botón fijo “Cargar último guardado”, el texto cambia a **“Empezar de nuevo”** cuando no hay guardado válido. El comportamiento es el mismo (`reload_last_save()`), pero la interfaz es más explícita. Es la mitigación recomendada en el apartado de riesgos.
- **Curación de la cama:** se aplica al elegir la opción (no al cerrar el diálogo), con desconexión posterior para que no se repita.
- **Pausa → Salir:** la pestaña muestra los tres botones (**Volver al título**, **Sí, salir**, **Seguir jugando**) con foco inicial en **Seguir jugando**.

### 11.4 Validación real

- `--headless --editor --quit`: sin errores de parseo, recursos ni scripts.
- Ejecución headless del proyecto: sin errores de script.
- Smoke test temporal (eliminado después): **50 comprobaciones, 0 fallos**. Cubrió título sin/con guardado, flujo de doble confirmación y borrado, cancelaciones, cofres (entrega, reinteracción bloqueada, persistencia), guardado v3, recarga, cama (HP 40 → 100), pausa → título, derrota sin restauración de HP, Game Over en ambas ramas, restauración de HP al cargar, compatibilidad de lectura v2 y coherencia de instancia del combatiente entre `World` y `GameState`.

### 11.5 Cobertura no incluida en el smoke test

- Cancelación con `Escape` en ambos pasos de confirmación (se probó con el botón **Cancelar**).
- Lectura de un guardado v1 (se probó v2; el código trata los campos ausentes como listas vacías, pero v1 no se ejecutó explícitamente).
- Validación visual e interactiva (resoluciones, foco de teclado, solapamientos), pendiente de revisión manual.
