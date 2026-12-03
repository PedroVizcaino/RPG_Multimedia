# Estado actual del juego

**Proyecto:** RPG_Multimedia  
**Motor:** Godot 4.7.2 stable  
**Lenguaje:** GDScript 2.0 con tipado estático  
**Renderizador:** GL Compatibility  
**Escena principal:** `res://scenes/title_screen.tscn`  
**Fecha de análisis:** 2 de diciembre de 2026

---

## 1. Resumen ejecutivo

El proyecto es un RPG 2D top-down jugable de principio a fin dentro de su alcance actual. Ya incluye:

- Pantalla de título con **Nueva Partida**, **Continuar** y **Salir**.
- Borrado del guardado anterior al empezar una partida nueva, con doble confirmación.
- Un mundo exterior dividido en **cinco zonas conectadas**: Valle Central (2400×1800), Zona Norte (1800×1400), Zona Este (2000×1400), Zona Oeste (1800×1400) y Zona Noreste (1800×1400), con cámara limitada y portales de viaje.
- Ocho casas visitables con interiores independientes (tres en el valle y una en cada una de las zonas Norte, Oeste y Noreste, más dos en el Este).
- Transiciones de escena con retorno exacto a la puerta de origen y al exterior correcto.
- Movimiento del jugador y colisiones.
- Sistema de diálogos con opciones.
- Combate por turnos con tipos elementales.
- Acompañante Lía reclutable en la Casa 3, con progreso independiente y tipo Agua.
- Combate secuencial con todos los miembros vivos del equipo, objetivos enemigos aleatorios y EXP para cada aliado vivo.
- Pantalla de **Game Over** con carga del último guardado o vuelta al título.
- Pantalla de **Victoria** tras derrotar a los cinco guardianes y superar el combate final contra J.Ramón, con resumen del equipo, guardianes y cofres.
- Menú de pausa con perfil, mapa, misión, equipo, inventario, guardado y salida.
- Progresión visible: nivel, experiencia, barra de EXP y estadísticas (Vida, Ataque y Defensa) en el perfil y en la pestaña Equipo.
- Inventario con objetos consumibles y pociones aplicables a un aliado elegido.
- Dos camas funcionales que restauran toda la HP del equipo.
- Seis cofres con objetos y apertura persistente, incluyendo uno en Zona Norte y otro en Zona Este.
- Cinco Guardianes Elementales humanos con sprites y retratos pixel-art, persistencia de derrotas y sus nombres visibles integrados en misión y diálogos.
- Tras vencer a los cinco guardianes, el Guía revela su identidad como J.Ramón y reta al equipo a un combate final de 200 HP.
- Misión principal “La Paz de los Cinco Elementos”, con checklist dinámico y combate final contra J.Ramón.
- Guardado y carga en JSON (versión 7), incluyendo equipo, reclutamiento y si se habló con el Guía.
- Persistencia de vida, nivel, experiencia y estadísticas individuales, inventario, posición, escena actual, exterior de retorno, enemigos derrotados y cofres abiertos.

La Fase Visual 1 sustituyó el placeholder del jugador, NPCs y decoración de interiores por sprites pixel-art. La Fase Visual 2 añade tiles de terreno, caminos, fachadas de casa y decoración de `Serene_Village_48x48.png` a las cinco zonas exteriores. Los cinco Guardianes Elementales usan sprites/retratos de `assets/Characters_free/`; parte de la interfaz conserva placeholders. No hay música ni efectos de sonido.

La **Fase Visual 3** (3 de diciembre de 2026) define mejor las texturas y llena los escenarios:

- **Nitidez:** todo el pixel art se dibuja a escala 1:1 (sin estirar camas, mesas, paredes ni plantas), los sprites se colocan en píxeles enteros y el proyecto activa `snap_2d_transforms_to_pixel` y `snap_2d_vertices_to_pixel`. Se corrigieron recortes erróneos del atlas: el tile de tierra no estaba registrado en el TileSet, el "agua" y las "rocas" apuntaban a celdas de tierra o casi vacías, el suelo interior usaba un tile de pared y las fachadas incluían el porche de la casa vecina del atlas. Se eliminó el tinte que apagaba los colores de cada zona.
- **Exteriores** (`exterior_visuals.gd`): césped con variaciones, caminos de tierra con bordes de transición, caminos desde cada puerta hasta la red de caminos, playa con orilla y mar en el Este, bosque en los cuatro bordes (abierto en los portales), estanques en el Valle y el Norte, casas con jardineras, buzón, arbustos y vallas, y vegetación dispersa propia de cada zona (flores y arbustos en el Valle, bosque y setas en el Norte, troncos y guijarros en el Este, ruinas y rocas en el Oeste, rocas altas en el Noreste). La colocación es determinista y respeta zonas reservadas alrededor de casas, puertas, portales, cofres, NPCs, enemigos, obstáculos y el punto de aparición; los árboles nuevos solo tienen colisión en el tronco y guardan distancia entre sí para no cerrar el paso. El jugador queda detrás de árboles, rocas y casas cuando pasa por encima de su base.
- **Interiores** (`interior_scene.gd`): suelo y pared superior de dos tiles con estilo propio por casa, muros con remate oscuro, puerta encajada en el muro inferior, cámara centrada en la habitación, muebles nativos (cama, mesa con taburetes, escritorio, alfombras) y decoración por casa (ventanas y cuadros en la pared; estanterías, armarios, chimenea, plantas, lámparas y cestas), con colisión solo en la base de los muebles grandes y sin ocupar el paso entre la puerta, los NPCs y los muebles.

La **Fase de Sonido** (3 de diciembre de 2026) añade una banda sonora original. Todas las pistas se compusieron nota a nota y se sintetizaron desde cero en `tools/music/compose_music.py` (Python + NumPy/SciPy, sin samples externos), por lo que no tienen copyright de terceros. Están en `assets/audio/music/` en formato OGG Vorbis:

- `title` (pantalla de título), `village` (Valle Central), `wilds` (Norte, Este, Oeste y Noreste), `house` (todas las casas), `battle` (combate normal), `boss` (Coloso Elemental y J.Ramón), `victory` (pantalla final), `game_over` (derrota) y `battle_win`, una sintonía corta que no se repite y suena al ganar un combate.
- El autoload `MusicManager` (`scripts/music_manager.gd`) elige la pista según la escena, usa `SceneManager.transition_started` y `scene_changed`, y cambia de pista con un fundido cruzado entre dos `AudioStreamPlayer`. Los bucles se activan por código (`AudioStreamOggVorbis.loop`).
- `BattleScene` pide la música de combate al empezar, la sintonía de victoria al ganar y recupera la pista de la escena al cerrarse. El nuevo campo `BattlerData.is_boss` selecciona la pista de jefe.

La **Fase de Interfaz** (3 de diciembre de 2026) mejora los menús y la presentación:

- **Retratos de cara:** `assets/portraits/` contiene retratos de busto de 64×64 del Héroe, Lía, los cinco guardianes y J.Ramón. Se generan con `tools/portraits/make_portraits.py`, que recorta el busto frontal de la hoja LimeZu `Characters_MV.png` a escala 1:1, recolorea pelo y ropa según el elemento, añade accesorios pixel-art (llamas, corona de hojas, gota, rayo, corona de gemas, cuernos), un fondo tramado y un marco dorado con medallón del elemento. `portrait_hero.tres`, `portrait_lia.tres` y el campo `portrait` de cada `enemy_battler*.tres` apuntan a estas imágenes. `overworld_texture` sigue usando el cuerpo entero, así que en el mapa no cambia nada. Los diálogos de NPCs muestran el busto (cabeza y hombros) de su sprite de 48×96 (`NPC._get_bust_region`).
- **Navegación con WASD:** `project.godot` redefine `ui_up/down/left/right` con flechas, W/A/S/D (tecla física), cruceta y stick del mando. En combate, el primer ataque disponible recibe el foco al empezar cada turno.
- **Pantalla de controles:** `scenes/controls_screen.tscn` y `scripts/controls_screen.gd` aparecen al pulsar Nueva Partida (después de la doble confirmación, si había guardado). Muestran tarjetas con teclas, el objetivo y las ventajas elementales, y el botón «Comenzar Aventura [Enter]» llama a `GameState.start_new_game()`. Al pulsar Continuar se entra directamente en la partida guardada.
- **Tema visual:** `resources/ui_theme.tres` es ahora el tema global del proyecto (`gui/theme/custom`). Incluye paneles 9-patch pixel-art con doble borde dorado y bronce sobre azul noche (`assets/ui/*.png`, generados con `tools/ui/make_ui_textures.py`), botones con estados diferenciados, barras de vida (verde, amarilla o roja según el porcentaje, con `UIStyle.apply_hp_bar`) y de EXP en cian, separadores dorados y variaciones de tipo (`HeaderLabel`, `SubtleLabel`, `TitleLabel`, `InnerPanel`, `PortraitFrame`, `KeyCap`, `AccentButton`, `ExpBar`). `scripts/ui_style.gd` (`UIStyle`) centraliza los colores e insignias de cada elemento y los retratos enmarcados. Las pantallas de título, game over, victoria y controles, y el combate, usan de fondo una vista del Valle (`assets/ui/title_background.png`) con el Héroe y Lía.

Los nueve NPCs usan ahora el recorte frontal de su personaje (`48×96`, fila `y = 0`). Piroguardia Ignis y Vigía de la Marea usan el fotograma frontal (`16×32`, región `x = 48`) de sus hojas idle. Los ataques conservan sus IDs, tipos y poder 18, con estos nombres visibles: Llama de Éter, Marea Celeste, Cólera Silvana y Lanza Fulminante.

Al derrotar a los cinco guardianes, volver al Guía del Valle inicia un diálogo de revelación: cambia su nombre visible a **J.Ramón** y, al cerrar el diálogo, empieza el combate final. El recurso `enemy_battler_jramon.tres` define 200 HP, Ataque 24, Defensa 16 y EXP 200. La misión solo queda completada después de vencerlo; su ID persistente es `jramon_final_boss_1`.

El proyecto se encuentra en estado de **vertical slice**: los sistemas principales están conectados y son funcionales, pero falta contenido, arte definitivo y varios sistemas de juego (misiones secundarias, audio, menús de guardado, etc.).

**Validación realizada:** Godot 4.7.2 headless carga el proyecto sin errores. El smoke test del combate final verificó el cambio a J.Ramón, el diálogo al derrotar a los cinco guardianes, el combate de 200 HP, el objetivo de misión y la persistencia de su derrota. La validación visual previa comprobó los nueve recortes frontales, la opacidad de los sprites, los dos guardianes con frame frontal y el nombre, tipo y potencia de los cuatro ataques. El smoke test temporal de Fase Visual 2 comprobó **105 aserciones y 0 fallos** en las cinco escenas, dimensiones de mapas, coordenadas de jugador/NPCs/enemigos/puertas/portales/cofres, capas de TileMap, colisiones y recortes de casas. Se mantienen los resultados de la Fase Visual 1 (82 comprobaciones, 0 fallos), iteración 10 (38), iteración 9 (26) y zonas (61). Los scripts temporales de validación se retiraron.

---

## 2. Configuración del proyecto

### Autoloads

| Autoload | Script | Función |
|---|---|---|
| `GameState` | `scripts/game_state.gd` | Estado global del jugador, equipo, misión, inventario, zona, escena, enemigos derrotados, cofres y ciclo de partida. |
| `SceneManager` | `scripts/scene_manager.gd` | Cambio de escenas, posición de retorno, exterior de retorno, spawn pendiente, portales, navegación y fundido visual de 0,15 s; en headless conserva el cambio inmediato. |

### Escena principal

- `run/main_scene = "res://scenes/title_screen.tscn"`.
- El título inicia la sesión y desde él se entra al mundo o se continúa una partida.
- `world.tscn`, `north_zone.tscn`, `east_zone.tscn`, `west_zone.tscn`, `northeast_zone.tscn`, `game_over.tscn` y los interiores se cargan desde el título o desde el flujo de juego.

### Display

- `window/stretch/mode = "canvas_items"`
- `window/stretch/aspect = "expand"`

La interfaz está construida con anclas y contenedores para adaptarse a distintos tamaños de ventana.

### Input Map

| Acción | Teclas |
|---|---|
| `move_left` | A |
| `move_right` | D |
| `move_up` | W |
| `move_down` | S |
| `ui_accept` | Enter / Space (acciones por defecto de Godot) |
| `ui_cancel` | Escape |

### Renderizado

- Renderizador principal: GL Compatibility.
- Filtro de texturas por defecto: nearest.
- Física 3D configurada con Jolt, aunque el juego es 2D.

---

## 3. Arquitectura general

### Scripts principales

| Script | Responsabilidad |
|---|---|
| `title_screen.gd` | Pantalla de título, Continuar, Salir y borrado del guardado en dos pasos. |
| `game_over.gd` | Pantalla de derrota con carga del último guardado o vuelta al título. |
| `scene_manager.gd` | Transiciones, retorno, spawn pendiente, protección y fundido gráfico. |
| `game_state.gd` | Estado global persistente, equipo, reclutamiento, misión principal, progreso de guardianes, cofres, ciclo de partida y guardado. |
| `save_system.gd` | Serialización JSON v7, lectura, validación y borrado del guardado; acepta formatos anteriores. |
| `world.gd` | Especializa el diálogo del Guía, muestra el avance y activa la pantalla de victoria al completar la misión. |
| `exterior_scene.gd` | Lógica común de los cinco exteriores: cámara, contexto, restauración, puertas, portales, props, NPCs, enemigos, combate, diálogos y pausa. |
| `exterior_visuals.gd` | Construcción visual de los cinco mapas mediante TileMapLayers, atlas por estilo, carteles de portales y fachadas. Conserva `Ground` y los nodos de colisión/interacción. |
| `interior_scene.gd` | Lógica común de las ocho casas, tiles de suelo y decoración atlas generada en ejecución y reclutamiento contextual de Lía. |
| `door_trigger.gd` | Puerta y portal reutilizable basado en `Area2D`. |
| `interactable_prop.gd` | Cama y cofre reutilizables con interacción por `ui_accept`. |
| `player.gd` | Movimiento, cámara, bloqueo y selección de animación según dirección/velocidad. |
| `pause_menu.gd` | Menú de pausa con pestaña Misión, tarjetas de equipo y selección del objetivo de pociones. |
| `victory_screen.gd` | Resumen final de equipo, guardianes derrotados y cofres abiertos; retorno al título. |
| `dialog_ui.gd` | Interfaz de diálogos con opciones. |
| `battle_scene.gd` | Combate por turnos con acciones secuenciales del equipo, objetivos aleatorios, recompensa y niveles. |
| `enemy_overworld.gd` | Enemigo del mapa y activación del combate. |
| `npc.gd` | NPC interactuable con sprite regional y retrato de diálogo. |
| `battler_data.gd` | Datos de combatiente, HP, nivel, experiencia, recompensa de EXP y progresión. |
| `item_data.gd` | Datos de objetos. |
| `attack_data.gd` | Datos de ataques. |
| `dialog_option.gd` | Opción de diálogo. |
| `element_types.gd` | Tipos elementales y matriz de efectividad. |

### Recursos de datos

- `player_battler.tres` (retrato AtlasTexture del Héroe)
- `companion_lia.tres` (retrato AtlasTexture de Lía)
- `portrait_hero.tres`, `portrait_lia.tres`
- `interior_tileset.tres` (atlas interiores 48×48)
- `exterior_tileset.tres` (atlas exterior 48×48, fuentes visuales y físicas)
- `enemy_battler.tres`, `enemy_battler_north.tres`, `enemy_battler_east.tres`, `enemy_battler_west.tres`, `enemy_battler_northeast.tres`
- `attack_fuego.tres`, `attack_agua.tres`, `attack_planta.tres`, `attack_electrico.tres`
- `item_pocion.tres`, `item_superpocion.tres`
- `ui_theme.tres`

### Escenas

- `title_screen.tscn`
- `game_over.tscn`
- `world.tscn`, `north_zone.tscn`, `east_zone.tscn`, `west_zone.tscn`, `northeast_zone.tscn`
- `house1.tscn`, `house2.tscn`, `house3.tscn`
- `north_house1.tscn`, `east_house1.tscn`, `east_house2.tscn`, `west_house1.tscn`, `northeast_house1.tscn`
- `player.tscn`
- `npc.tscn`
- `victory_screen.tscn`
- `enemy_overworld.tscn`
- `door_trigger.tscn`
- `interactable_prop.tscn`
- `dialog_ui.tscn`
- `pause_menu.tscn`
- `battle_scene.tscn`
- `exterior_visuals.tscn` (capas reutilizables para mapas exteriores)

---

## 4. Flujo de escenas

```text
TitleScreen.tscn
  ├─ Nueva Partida → World.tscn
  ├─ Continuar     → World.tscn → (redirección a la escena guardada)
  └─ Salir         → cierre del juego

World.tscn (Valle Central)
  ├─ Puerta Casa 1/2/3 → House1/2/3.tscn → salida → World (frente a la casa)
  ├─ PortalNorth → NorthZone.tscn (Zona Norte)
  └─ PortalEast  → EastZone.tscn (Zona Este)
  └─ PortalWest  → WestZone.tscn (Ruinas Antiguas)

NorthZone.tscn (Zona Norte)
  ├─ PortalSouth → World.tscn (Valle Central)
  ├─ PortalEast → NortheastZone.tscn (Cumbre Tempestuosa)
  └─ Puerta Casa del Norte → NorthHouse1.tscn → salida → NorthZone

EastZone.tscn (Zona Este)
  ├─ PortalWest → World.tscn (Valle Central)
  ├─ PortalNorth → NortheastZone.tscn (Cumbre Tempestuosa)
  ├─ Puerta Casa de la Costa → EastHouse1.tscn → salida → EastZone
  └─ Puerta Casa del Faro → EastHouse2.tscn → salida → EastZone

WestZone.tscn (Ruinas Antiguas)
  ├─ PortalEast → World.tscn (Valle Central)
  └─ Puerta Casa de las Ruinas → WestHouse1.tscn → salida → WestZone

NortheastZone.tscn (Cumbre Tempestuosa)
  ├─ PortalWest → NorthZone.tscn
  ├─ PortalSouth → EastZone.tscn
  └─ Puerta Refugio → NortheastHouse1.tscn → salida → NortheastZone

Cualquier exterior
  └─ Derrota en combate → GameOver.tscn

GameOver.tscn
  ├─ Cargar último guardado → escena guardada (exterior o casa)
  └─ Menú Principal          → TitleScreen.tscn

World.tscn
  └─ Guía del Valle: misión incompleta → muestra consejo y guardianes pendientes
     Guía del Valle: cinco guardianes derrotados → diálogo final → VictoryScreen.tscn

VictoryScreen.tscn
  └─ Volver al Menú Principal → TitleScreen.tscn
```

### Pantalla de título

- **Nueva Partida**:
  - Sin guardado: reinicia `GameState` y entra a `world.tscn`.
  - Con guardado: pide dos confirmaciones antes de borrar `savegame.save`.
  - Si el borrado falla, no inicia la partida y muestra un aviso.
- **Continuar**: solo se habilita si `SaveSystem.has_valid_save()` es verdadero.
- **Salir**: cierra el juego.
- `Escape` cancela las confirmaciones abiertas.

### Game Over

- Se muestra al perder un combate.
- **Cargar último guardado** restaura el guardado; si no existe, inicia una partida nueva.
- **Menú Principal** vuelve al título sin borrar el guardado.
- La HP permanece a 0 hasta cargar una partida o empezar otra.

### Funcionamiento de `SceneManager`

- `EXTERIOR_SCENES` registra `world.tscn`, `north_zone.tscn`, `east_zone.tscn`, `west_zone.tscn` y `northeast_zone.tscn`.
- `last_exterior_scene` recuerda el exterior desde el que se entró en una casa; por defecto es `world.tscn`.
- `enter_house(target_scene, return_position, exterior_scene)` guarda el punto de retorno y registra el exterior de origen.
- `exit_interior()` usa la posición de retorno guardada y el `last_exterior_scene`, no un destino fijo.
- `travel_to_exterior(target, spawn)` cambia entre exteriores, fija el spawn y actualiza `last_exterior_scene`.
- `consume_pending_spawn(fallback)` entrega la posición de aparición a la escena nueva.
- `notify_scene_ready(scene_path)` actualiza la escena actual, registra el exterior si corresponde y reactiva las puertas tras una breve protección de 300 ms.
- Las transiciones gráficas usan una capa negra interna y un fundido de 0,15 s; el flujo headless evita la animación.
- `is_exterior_scene(path)` y `get_exterior_default_spawn(path)` resuelven casos de carga y respaldo.
- `reset_for_new_game()` limpia retorno, spawn pendiente y bloqueo, y vuelve a `world.tscn`.
- `go_to_title()` y `go_to_game_over()` cubren el ciclo de partida.
- La posición de retorno de una casa se calcula como `puerta.global_position + spawn_offset`.
- Los portales usan su export `portal_spawn` como posición absoluta de llegada.
- Las puertas, portales, camas y cofres se activan con `ui_accept`, no automáticamente al pisarlos.

### Protecciones

- No se puede iniciar una transición mientras otra está en curso; la redirección al cargar una partida usa un permiso explícito.
- Puertas, portales, NPCs, camas y cofres quedan bloqueados durante pausa, diálogo y combate.
- Al volver a un exterior, el jugador aparece fuera del área del portal de retorno para evitar reactivaciones inmediatas.
- Al cargar una partida guardada dentro de una casa, el exterior de retorno se restaura antes de redirigir.

---

## 5. Mundos exteriores

Los cinco exteriores comparten `ExteriorScene`: cámara derivada del `Ground`, contexto de zona, recolección recursiva de NPCs/enemigos/puertas/props, restauración de sesión, combate, diálogos y pausa. `world.gd` es una subclase fina de `ExteriorScene`; las otras cuatro escenas usan `exterior_scene.gd` directamente.

Cada zona instancia `ExteriorVisuals`, que configura las capas `GroundLayer`, `PathsLayer`, `DecorLayer` y `CollisionLayer` con el atlas `Serene_Village_48x48.png`. El código oculta los `ColorRect` decorativos antiguos, pero mantiene `Ground` (y sus dimensiones exactas) como referencia de cámara; también conserva los cuerpos físicos, puertas, portales, cofres, NPCs y enemigos en sus posiciones actuales. La capa física del TileSet define colisiones para agua, acantilados, árboles y rocas; el agua se usa en la costa Este y los obstáculos existentes mantienen además sus colisiones originales.

- Valle Central: hierba, caminos de tierra, fachadas de tejado rojo y carteles junto a los tres portales.
- Zona Norte: pradera boscosa, franja de montaña, camino, árboles, casa de tejado verde y señales.
- Zona Este: costa con arena y agua sólida, camino de tierra, árboles, casa de tejado azul y señales.
- Zona Oeste: patio de ruinas, camino de piedra/tierra, rocas y columnas.
- Zona Noreste: cresta pétrea, camino de ascenso, rocas y señalización de portales.

### 5.1 Valle Central (`world.tscn`)

- Tamaño: 2400×1800.
- Suelo verde con caminos de tierra.
- Zona de NPC al norte.
- Claro del enemigo al sureste.
- Muros en los cuatro bordes.
- Rocas y árboles con colisión.

| Elemento | Posición |
|---|---|
| Spawn inicial del jugador | `(260, 900)` |
| NPC Guía del Valle | `(800, 340)` |
| Guardián del Bosque | `(1950, 1420)` |
| Casa 1 | Cuerpo en `(340, 340)`, puerta en `(340, 430)` |
| Casa 2 | Cuerpo en `(1220, 300)`, puerta en `(1220, 390)` |
| Casa 3 | Cuerpo en `(2120, 380)`, puerta en `(2120, 470)` |
| Cofre de Poción | `(600, 780)` |
| Cofre de Superpoción | `(1750, 1050)` |
| Portal Norte | `(1200, 90)` |
| Portal Este | `(2310, 900)` |
| Portal Oeste | `(90, 900)` |

Las tres casas siguen el patrón de `StaticBody2D` con pared, tejado, etiqueta, colisión y una instancia de `DoorTrigger` en la fachada inferior. Los cofres del valle conservan su persistencia mediante `chest_id`.

### 5.2 Zona Norte (`north_zone.tscn`)

- Tamaño: 1800×1400.
- Temática de bosque y montaña, con tonos verde pizarra y marrones.
- Franja de montaña al norte, sendero vertical, parches de bosque y un claro para el enemigo.
- Un cofre `north_chest_1` con una Poción; no añade camas funcionales.

| Elemento | Posición |
|---|---|
| Spawn por defecto | `(900, 1200)` |
| Portal Sur | `(900, 1300)` → `world.tscn`, llegada en `(1200, 160)` |
| Portal Este | `(1710, 700)` → `northeast_zone.tscn`, llegada en `(180, 700)` |
| Casa del Norte | Cuerpo en `(500, 320)`, puerta en `(500, 410)` |
| Enemigo Piroguardia Ignis | `(1350, 800)`, `enemy_id = "north_enemy_1"` |
| Cofre de Poción | `(420, 850)` |

La puerta de la Casa del Norte usa `spawn_offset = (0, 50)`, por lo que al salir el jugador reaparece en `(500, 460)`.

### 5.3 Zona Este (`east_zone.tscn`)

- Tamaño: 2000×1400.
- Temática de costa y pradera, con tonos azul verdoso y arena.
- Franja de costa al este, playa, praderas y un claro para el enemigo.
- Un cofre `east_chest_1` con una Superpoción; no añade camas funcionales.

| Elemento | Posición |
|---|---|
| Spawn por defecto | `(200, 700)` |
| Portal Oeste | `(90, 700)` → `world.tscn`, llegada en `(2230, 900)` |
| Portal Norte | `(1000, 90)` → `northeast_zone.tscn`, llegada en `(900, 1210)` |
| Casa de la Costa | Cuerpo en `(500, 400)`, puerta en `(500, 490)` |
| Casa del Faro | Cuerpo en `(1250, 350)`, puerta en `(1250, 440)` |
| Enemigo Vigía de la Marea | `(1600, 950)`, `enemy_id = "east_enemy_1"` |
| Cofre de Superpoción | `(1100, 700)` |

Ambas casas usan `spawn_offset = (0, 50)`: la salida deja al jugador en `(500, 540)` y `(1250, 490)` respectivamente.

### 5.4 Zona Oeste — Ruinas Antiguas (`west_zone.tscn`)

- Tamaño: 1800×1400.
- Suelo de piedra gris pizarra; patio, camino y ruinas con columnas y escombros placeholder.
- Muros con colisión de 40 px en los cuatro bordes.
- Casa de las Ruinas con el NPC Erudito Kael, que ofrece opciones sobre las ruinas y el Centinela Voltaico.
- Cofre `west_chest_1` con una Poción.
- Centinela Voltaico (`west_enemy_1`): Eléctrico, 105 HP, Ataque 17, Defensa 11 y recompensa de 75 EXP; usa ataques Eléctrico y Agua.

| Elemento | Posición |
|---|---|
| Spawn por defecto | `(1620, 700)` |
| Portal Este | `(1710, 700)` → `world.tscn`, llegada en `(170, 900)` |
| Casa de las Ruinas | Cuerpo en `(450, 320)`, puerta en `(450, 410)` |
| Cofre de Poción | `(850, 740)` |
| Centinela Voltaico | `(1270, 920)`, `enemy_id = "west_enemy_1"` |

### 5.5 Zona Noreste — Cumbre Tempestuosa (`northeast_zone.tscn`)

- Tamaño: 1800×1400.
- Suelo violeta oscuro de tormenta, cresta, sendero de cumbre y rocas placeholder.
- Muros con colisión de 40 px en los cuatro bordes.
- Refugio de la Cumbre con Vigía Soren y una cama funcional.
- Cofre `northeast_chest_1` con una Superpoción.
- Jefe Coloso Elemental (`northeast_boss_1`): Fuego, 140 HP, Ataque 20, Defensa 13 y recompensa de 120 EXP; usa ataques de Fuego, Agua y Eléctrico.

| Elemento | Posición |
|---|---|
| Spawn por defecto | `(200, 700)` |
| Portal Oeste | `(90, 700)` → `north_zone.tscn`, llegada en `(1620, 700)` |
| Portal Sur | `(900, 1300)` → `east_zone.tscn`, llegada en `(1000, 170)` |
| Refugio de la Cumbre | Cuerpo en `(450, 320)`, puerta en `(450, 410)` |
| Cofre de Superpoción | `(850, 700)` |
| Coloso Elemental | `(1350, 920)`, `enemy_id = "northeast_boss_1"` |

### 5.6 Portales entre zonas

| Portal | Origen | Destino | `portal_spawn` |
|---|---|---|---|
| `PortalNorth` | `world.tscn` `(1200, 90)` | `north_zone.tscn` | `(900, 1210)` |
| `PortalSouth` | `north_zone.tscn` `(900, 1300)` | `world.tscn` | `(1200, 160)` |
| `PortalEast` | `north_zone.tscn` `(1710, 700)` | `northeast_zone.tscn` | `(180, 700)` |
| `PortalWest` | `northeast_zone.tscn` `(90, 700)` | `north_zone.tscn` | `(1620, 700)` |
| `PortalNorth` | `east_zone.tscn` `(1000, 90)` | `northeast_zone.tscn` | `(900, 1210)` |
| `PortalSouth` | `northeast_zone.tscn` `(900, 1300)` | `east_zone.tscn` | `(1000, 170)` |
| `PortalEast` | `world.tscn` `(2310, 900)` | `east_zone.tscn` | `(170, 700)` |
| `PortalWest` | `east_zone.tscn` `(90, 700)` | `world.tscn` | `(2230, 900)` |
| `PortalWest` | `world.tscn` `(90, 900)` | `west_zone.tscn` | `(1620, 700)` |
| `PortalEast` | `west_zone.tscn` `(1710, 700)` | `world.tscn` | `(170, 900)` |

Los portales reutilizan `DoorTrigger` con `is_map_portal = true` y `portal_spawn`. Se activan con `[Enter] Viajar a...`; no son automáticos. Los spawns están calculados para quedar fuera del área de activación del portal de retorno (88×40) y evitar bucles. El valle, Norte y Este forman el circuito con la Cumbre; la Zona Oeste añade un enlace de ida y vuelta al valle.

---

## 6. Interiores

| Escena | Tamaño | Contenido | NPCs |
|---|---|---|---|
| `house1.tscn` | 640×480 | Suelo, paredes, alfombra, cama funcional, mesa | Ninguno |
| `house2.tscn` | 640×480 | Suelo, paredes, alfombra, mesa, cama decorativa | Mira |
| `house3.tscn` | 800×600 | Suelo, paredes, alfombra, mesa de trabajo, cama decorativa | Bruno y Lía |
| `north_house1.tscn` | 640×480 | Suelo, paredes, alfombra, mesa, cama decorativa | Iara |
| `east_house1.tscn` | 640×480 | Suelo, paredes, alfombra, mesa, cama decorativa | Luma |
| `east_house2.tscn` | 640×480 | Suelo, paredes, alfombra, mesa, cama decorativa | Tavi |
| `west_house1.tscn` | 640×480 | Suelo, paredes, mesa de estudio | Erudito Kael |
| `northeast_house1.tscn` | 640×480 | Suelo, paredes, mesa, cama funcional | Vigía Soren |

Cada interior incluye:

- `Backdrop` oscuro para rodear la habitación.
- Paredes con colisión.
- Muebles con colisión.
- `Player` con cámara limitada al tamaño de la habitación.
- `DialogUI`.
- `PauseMenu`.
- `ExitDoor` con `is_exit = true` y **sin** `target_scene`: el destino lo decide `SceneManager.last_exterior_scene`.
- `InteriorScene` añade suelo y mobiliario desde los atlas compartidos en tiempo de ejecución; los `StaticBody2D` y áreas de interacción existentes se conservan.

### Camas funcionales

- Las camas funcionales son instancias de `interactable_prop.tscn` en modo `BED`, en Casa 1 y el Refugio de la Cumbre.
- Se activa con `ui_accept` al acercarse.
- Muestra un diálogo de confirmación con **Sí, descansar** / **No, gracias**.
- Al confirmar, `GameState.heal_party_full()` restaura el 100 % de la HP de todo el equipo.
- Si la HP ya está completa, muestra un mensaje y no abre opciones.

### Cámara

`Player.set_camera_limits()` ajusta los límites de la `Camera2D` al `Rect2` del suelo de la habitación.

### Puntos de entrada

| Casa | Entrada |
|---|---|
| Casa 1 | `(320, 380)` |
| Casa 2 | `(320, 380)` |
| Casa 3 | `(400, 500)` |
| Casa del Norte | `(320, 380)` |
| Casa de la Costa | `(320, 380)` |
| Casa del Faro | `(320, 380)` |
| Casa de las Ruinas | `(320, 380)` |
| Refugio de la Cumbre | `(320, 380)` |

### Salidas

| Casa | Salida | Retorno al exterior |
|---|---|---|
| Casa 1 | `(320, 440)` | `world.tscn` `(340, 480)` |
| Casa 2 | `(320, 440)` | `world.tscn` `(1220, 440)` |
| Casa 3 | `(400, 560)` | `world.tscn` `(2120, 520)` |
| Casa del Norte | `(320, 440)` | `north_zone.tscn` `(500, 460)` |
| Casa de la Costa | `(320, 440)` | `east_zone.tscn` `(500, 540)` |
| Casa del Faro | `(320, 440)` | `east_zone.tscn` `(1250, 490)` |
| Casa de las Ruinas | `(320, 440)` | `west_zone.tscn` `(450, 460)` |
| Refugio de la Cumbre | `(320, 440)` | `northeast_zone.tscn` `(450, 460)` |

---

## 7. Jugador

- `CharacterBody2D` con velocidad de 300 px/s.
- Movimiento mediante `Input.get_vector()`.
- Colisión rectangular de 48×48.
- Cámara con suavizado.
- Grupo `"player"` para detección por áreas.
- `set_movement_enabled(false)` detiene el movimiento durante pausa, diálogo y combate.
- Sprite Alex en escala 3× con ocho animaciones idle/walk, filtro nearest y pies alineados a la colisión.
- Usa `AnimatedSprite2D` con ocho animaciones (`idle_*` y `walk_*`), usando la hoja existente de Alex y sprites nearest-neighbor escalados 3×.
- Mantiene la última dirección válida para reproducir la animación idle correcta al detenerse.

---

## 8. Menú de pausa

- `CanvasLayer` con `process_mode = PROCESS_MODE_ALWAYS`.
- Se abre y cierra con `Escape`.
- Capa 30, por encima del diálogo y del combate.
- Pausa el árbol con `get_tree().paused = true`.
- No se abre durante combate o diálogo.
- Al abrirse, bloquea movimiento, NPCs, puertas, camas y cofres.
- Muestra el retrato AtlasTexture del Héroe y de cada miembro de equipo que tenga retrato.

### Distribución

- Columna izquierda: retrato, nombre, nivel, tipo, barra de HP, HP textual, barra de EXP, etiqueta de EXP restante y bloque de Vida/Ataque/Defensa.
- Columna derecha: navegación y contenido desplazable.
- Botones: **Mapa**, **Misión**, **Equipo**, **Inventario**, **Guardar partida**, **Salir**.

### Pestaña Mapa

- Exteriores: minimapa esquemático con acentos por zona (valle, montaña, costa, ruinas y cumbre) y marcador del jugador.
- El dibujo se elige con `GameState.current_scene_path` mediante `_draw_exterior_minimap()`.
- Interiores: minimapa de habitación con suelo, mueble, salida y marcador.
- La zona se muestra con el nombre actual de `GameState.zone_name` y la etiqueta `(interior)` cuando `GameState.is_interior` es verdadero.

### Pestaña Equipo

- Lista los miembros de `GameState.party`.
- Soporta hasta 6 miembros visualmente.
- En la partida inicial solo está el Héroe; Lía se añade al aceptar su oferta en Casa 3.
- Cada tarjeta muestra nombre, nivel, tipo, Vida, Ataque, Defensa, barra de HP y progreso de EXP individual.
- Los retratos provienen del campo `BattlerData.portrait`; el perfil también muestra el retrato del miembro activo.

### Pestaña Misión

- Muestra “La Paz de los Cinco Elementos”, el objetivo actual destacado y el checklist de hitos.
- El objetivo avanza desde hablar con el Guía, recomendar reclutar a Lía (opcional), derrotar a los cinco guardianes y vencer a J.Ramón en el Valle Central.
- Se actualiza al abrir el menú y cuando cambia el progreso de la misión.
- El checklist incluye `slime_botanico_1` (Valle Central), `north_enemy_1` (Zona Norte), `east_enemy_1` (Zona Este), `west_enemy_1` (Zona Oeste) y `northeast_boss_1` (Zona Noreste).

### Pestaña Inventario

- Lista objetos con nombre, cantidad y descripción.
- Botón **Usar** para pociones.
- Con varios miembros, incluye un selector de objetivo con sus valores actuales de HP.
- El botón se deshabilita si el miembro seleccionado está a HP completa.
- Descuenta cantidad y elimina el objeto si llega a cero.

### Guardar partida

- Guarda en `user://savegame.save`.
- Muestra confirmación en el estado del menú.
- Registra HP, nivel, EXP, estadísticas, posición, escena, zona, inventario, punto de retorno, enemigos derrotados y cofres abiertos.

### Salir

- Pide confirmación y avisa de que los cambios no guardados se perderán.
- **Volver al título** cierra la pausa y navega a `title_screen.tscn`.
- **Sí, salir** cierra el juego.
- **Seguir jugando** vuelve al mapa.

---

## 9. Diálogos

### `DialogUI`

- `CanvasLayer` en capa 10.
- Panel inferior con nombre, texto, opciones y botón **Continuar**.
- Emite señales:
  - `dialog_started`
  - `dialog_finished`
  - `option_selected`
- Si no hay opciones, muestra directamente **Continuar**.
- Si hay opciones, al elegir una muestra la respuesta y habilita **Continuar**.

### NPCs

- `NPC` es un `StaticBody2D`.
- Tiene `InteractionZone` circular de radio 72.
- Muestra el nombre y `[Enter] Hablar` al acercarse.
- Se bloquea durante pausa, diálogo y combate.
- `World` contiene al Guía del Valle.
- `House2` contiene a Mira.
- `House3` contiene a Bruno y Lía.
- `NorthHouse1` contiene a Iara.
- `EastHouse1` contiene a Luma.
- `EastHouse2` contiene a Tavi.
- `WestHouse1` contiene a Erudito Kael.
- `NortheastHouse1` contiene a Vigía Soren.

### Contenido de diálogos

- **Guía del Valle:** explica tipos elementales y la ubicación del Guardián del Bosque.
- **Mira:** habla de su hogar, hierbas y consejos de pociones.
- **Bruno:** habla de artesanía, herramientas y los caminos del valle.
- **Lía:** antes de reclutarla ofrece acompañar al jugador o esperar; tras aceptar, su diálogo comenta la aventura compartida.
- **Iara:** advierte de Piroguardia Ignis y recomienda agua o ataques eléctricos.
- **Luma:** habla de la costa, del Vigía de la Marea y de la ventaja eléctrica.
- **Tavi:** explica rutas entre las zonas y consejos de combate elemental.
- **Erudito Kael:** explica la historia de las ruinas y ofrece consejos contra el Centinela Voltaico.
- **Vigía Soren:** habla de la tormenta, del Coloso Elemental y de la preparación para el combate.

---

## 10. Combate

### Estado

`BattleScene` es un `CanvasLayer` que se instancia sobre el mundo. El mundo queda bloqueado mientras dura el combate.

### Flujo

1. `START`: espera breve y presenta el combate.
2. `PLAYER_TURN`: cada aliado vivo elige un ataque en orden, empezando por el Héroe y continuando con Lía.
3. `ENEMY_TURN`: el enemigo elige un ataque aleatorio y un aliado vivo aleatorio como objetivo.
4. `WIN` o `LOSE`: aparece el botón de volver al mapa.

### Fórmula de daño

```text
daño = max(1, round((ataque + poder_ataque - defensa) * multiplicador_elemental))
```

### Héroe

| Estadística | Valor |
|---|---|
| Nombre | Héroe |
| Nivel | 1 |
| HP máximo | 100 |
| Ataque | 16 |
| Defensa | 10 |
| EXP inicial | 0 / 50 |
| Tipo | Fuego |

Ataques disponibles:

| Ataque | Tipo | Poder |
|---|---|---|
| Llama de Éter | Fuego | 18 |
| Marea Celeste | Agua | 18 |
| Cólera Silvana | Planta | 18 |
| Lanza Fulminante | Eléctrico | 18 |

### Progresión

- `BattlerData.gain_exp(amount)` suma EXP y devuelve `true` si hubo subida de nivel.
- Si `current_exp >= exp_to_next_level`, sube de nivel y conserva el exceso.
- Por cada nivel: `exp_to_next_level = roundi(exp_to_next_level * 1.5)`, `max_hp += 15`, `attack += 3`, `defense += 2` y curación completa.
- `get_remaining_exp()` devuelve `max(0, exp_to_next_level - current_exp)`.
- La recompensa de cada enemigo se define en `BattlerData.exp_reward`.
- El panel de combate muestra nombre, nivel y HP de cada aliado; el turno activo queda resaltado.

### Enemigos

| Enemigo | HP máximo | Ataque | Defensa | EXP | Tipo | Ataques | Zona |
|---|---|---|---|---|---|---|---|
| Guardián del Bosque | 85 | 14 | 8 | 40 | Planta | Cólera Silvana, Marea Celeste | Valle Central |
| Piroguardia Ignis | 95 | 16 | 10 | 60 | Fuego | Llama de Éter, Lanza Fulminante | Zona Norte |
| Vigía de la Marea | 100 | 15 | 11 | 70 | Agua | Marea Celeste, Lanza Fulminante | Zona Este |
| Centinela Voltaico | 105 | 17 | 11 | 75 | Eléctrico | Lanza Fulminante, Marea Celeste | Zona Oeste |
| Coloso Elemental | 140 | 20 | 13 | 120 | Fuego | Llama de Éter, Marea Celeste, Lanza Fulminante | Zona Noreste |
| J.Ramón (desafío final) | 200 | 24 | 16 | 200 | Fuego | Llama de Éter, Marea Celeste, Lanza Fulminante | Valle Central |

### Matriz elemental

| Atacante | Fuerte contra | Débil contra |
|---|---|---|
| Fuego | Planta ×2.0 | Agua ×0.5 |
| Planta | Agua ×2.0 | Fuego ×0.5, Eléctrico ×0.5 |
| Agua | Fuego ×2.0 | Planta ×0.5, Eléctrico ×0.5 |
| Eléctrico | Agua ×2.0 | — |

### Resultado

- **Victoria:** el enemigo se marca como derrotado y se elimina del mapa; cada miembro vivo recibe la `exp_reward` y el registro muestra EXP y subidas de nivel individuales.
- Los aliados derrotados no reciben EXP. Una subida de nivel cura al miembro que subió.
- **Derrota:** solo ocurre cuando todos los miembros del equipo tienen 0 HP o menos; entonces se muestra `game_over.tscn`.
- El HP de cada miembro se actualiza directamente en su `BattlerData` y se conserva al salir del combate.
- El enemigo derrotado no reaparece al cambiar de escena, cambiar de zona ni al recargar la partida.
- En Game Over, **Cargar último guardado** recupera la última partida; **Menú Principal** vuelve al título.

---

## 11. Enemigos en el mundo

- `EnemyOverworld` es un `Area2D`.
- IDs únicos actuales: `"slime_botanico_1"`, `"north_enemy_1"`, `"east_enemy_1"`, `"west_enemy_1"` y `"northeast_boss_1"`.
- Al tocar al jugador, emite `battle_triggered`.
- Tiene un cooldown de gracia de 1.5 segundos tras una derrota.
- `ExteriorScene` recorre el árbol de cada exterior y elimina los enemigos cuyo `enemy_id` esté marcado como derrotado.
- El estado de derrota se guarda y se restaura globalmente en `GameState.defeated_enemies`.

---

## 12. Inventario y objetos

Inventario inicial:

| Objeto | Cantidad | Efecto |
|---|---|---|
| Poción | 3 | Recupera 30 HP |
| Superpoción | 1 | Recupera 60 HP |

- Los objetos se duplican desde sus recursos `.tres` al inicializar la partida.
- La curación se limita al HP máximo.
- En equipo múltiple se selecciona el aliado objetivo; no se puede usar una poción sobre un miembro con la HP llena.
- El inventario se guarda y se carga desde JSON.

### Cofres

- El cofre de Poción entrega Poción; el de Superpoción entrega Superpoción.
- Al abrirse, `GameState.give_item()` acumula el objeto por `item_id` o lo añade.
- El mensaje muestra “¡Has encontrado [Objeto]!”.
- El `chest_id` se guarda en `GameState.opened_chests` y en el guardado.
- Un cofre abierto muestra “Este cofre ya está vacío” y no vuelve a entregar el objeto.
- Hay seis cofres: dos en el Valle Central y uno en cada zona Norte, Este, Oeste y Noreste.
- La cama no usa inventario: cura directamente al equipo.

### Misión principal y victoria

- `GameState` conserva si se habló con el Guía y calcula el estado de los cinco guardianes por sus IDs estables.
- El Guía del Valle marca el primer hito y muestra el número de guardianes derrotados, junto con las zonas aún pendientes.
- Al derrotar a los cinco guardianes, hablar de nuevo con el Guía y cerrar el diálogo, se completa la misión y se navega a `victory_screen.tscn`.
- La pantalla de victoria resume cada miembro del equipo con su nivel, el progreso `5/5` y cofres abiertos `X/6`; el botón permite volver al título mediante `SceneManager`.

---

## 13. Guardado y carga

### Archivo

```text
user://savegame.save
```

Ruta real en Linux (Flatpak/Godot habitual):

```text
~/.local/share/godot/app_userdata/RPG_Multimedia/savegame.save
```

### Formato

```json
{
  "version": 7,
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
  "companion_joined": true,
  "talked_to_guide": true,
  "main_mission_completed": false,
  "party": [
	{
	  "id": "hero",
	  "name": "Héroe",
	  "hp": 70,
	  "max_hp": 115,
	  "attack": 19,
	  "defense": 12,
	  "level": 2,
	  "current_exp": 35,
	  "exp_to_next_level": 75
	},
	{
	  "id": "lia",
	  "name": "Lía",
	  "hp": 80,
	  "max_hp": 90,
	  "attack": 14,
	  "defense": 12,
	  "level": 1,
	  "current_exp": 25,
	  "exp_to_next_level": 50
	}
  ],
  "inventory": [
	{
	  "item_id": "pocion",
	  "item_name": "Poción",
	  "description": "Recupera 30 puntos de vida (HP) del protagonista.",
	  "quantity": 1,
	  "heal_amount": 30
	}
  ],
  "defeated_enemies": ["north_enemy_1"],
  "opened_chests": ["world_chest_pocion"]
}
```

### Comportamiento

- La pantalla de título decide el flujo inicial:
  - **Nueva Partida** reinicia `GameState`; si hay guardado, lo borra tras dos confirmaciones. El equipo queda solo con el Héroe, en nivel 1, 0 EXP, estadísticas base y HP completa.
  - **Continuar** valida el archivo con `SaveSystem.has_valid_save()` y entra al mundo.
- Al arrancar desde Continuar, `World` comprueba si existe un guardado.
- Si la escena guardada es un exterior, restaura la posición y redirige a esa zona.
- Si la escena guardada es una casa, redirige automáticamente a ella y conserva `last_exterior_scene`.
- Al salir de una casa cargada desde guardado, el jugador aparece frente a la puerta correcta del exterior correcto.
- Se aceptan guardados v1–v6; si no contienen `party`, se restaura únicamente el Héroe y `companion_joined` queda en `false`.
- La versión 7 persiste `talked_to_guide` y `main_mission_completed`; si falta cualquiera de las claves al cargar un guardado antiguo, se usa `false`.
- Los campos de nivel/EXP/estadísticas ausentes en guardados antiguos se completan con los valores base de `player_battler.tres`.
- Si no tienen `last_exterior_scene`, se asume `world.tscn`.
- Si falta `opened_chests`, se interpreta como lista vacía.
- No hay ranuras múltiples ni menú de carga.
- No hay cifrado, checksum ni copia de seguridad.
- `SaveSystem.delete_save()` se usa desde la pantalla de título.
- Si Game Over no encuentra guardado, inicia una partida nueva sin crear archivo.

---

## 14. Controles actuales

| Acción | Entrada |
|---|---|
| Mover al jugador | W/A/S/D |
| Hablar / interactuar | Enter |
| Entrar o salir de una casa | Enter frente a la puerta |
| Viajar entre zonas | Enter frente a un portal |
| Descansar en la cama | Enter frente a la cama |
| Abrir un cofre | Enter frente al cofre |
| Abrir/cerrar pausa | Escape |
| Cancelar confirmaciones | Escape |
| Navegar por menús | Teclado / ratón |
| Elegir ataque | Botones del combate |

---

## 15. Validación técnica realizada

### Comprobaciones

- Apertura del proyecto en Godot 4.7.2 headless.
- Validación final tras la décima iteración: `flatpak run org.godotengine.Godot --headless --path /home/pedro/rpg-multimedia --editor --quit` terminó con código 0 y sin errores de parseo.
- Validación de Fase Visual 1: carga del proyecto en editor headless y smoke test temporal con **82 comprobaciones y 0 fallos**. Se validaron referencias de textura, ocho interiores, nueve NPCs, retratos, ocho animaciones del jugador, atlas, equipo/pausa/combate y el flujo de `SceneManager` sin fundido en headless.
- Corrección de recortes NPC: el atlas RPG Maker mide 576×768 y cada frame completo ocupa 48×96; las nueve instancias usan ahora regiones de ese tamaño con píxeles visibles. El recorte del Guía en `world.tscn` corrige la causa original (capturaba únicamente la parte inferior). Vigía Soren reutiliza un frame frontal disponible porque el atlas solo contiene ocho variantes frontales distintas.
- Corrección de interiores: `InteriorScene` usa el tile opaco de suelo de madera del atlas `Room_Builder_free_48x48.png`; sustituye los placeholders de paredes/muebles por sprites de atlas, pinta alfombras con una región decorativa y añade una planta en cada casa. Las colisiones, interacción/descanso, puertas y NPCs se conservan.
- Corrección de sprites interiores invisibles: los placeholders de `FloorDetails`, `Walls` y `Furniture` se sustituyen ahora por `Sprite2D` directamente (no `TextureRect` bajo el árbol Node2D), y el recorrido queda limitado a esas ramas para no alterar controles CanvasLayer como el Dimmer de pausa. Todos los sprites decorativos usan z absoluto 0, modulación blanca y visibilidad activa; jugador/NPC están en z 2.
- Corrección de paredes estiradas en interiores: las paredes ya no expanden una celda de 48×48 por toda la habitación; el recorte de pared verificado `(192,336,48,48)` se repite en sprites nearest-filtered por tramos, orientados según cada pared. Se ocultan solo sus `ColorRect`; se mantienen los cuatro cuerpos y colisiones por habitación.
- Smoke test de texturas de pared: validó las ocho casas, mosaicos de pared visibles con la región correcta, placeholders ocultos y colisiones conservadas; 0 fallos.
- Regiones verificadas en `Interiors_free_48x48.png` (768×4272): cama completa `(480,864,48,96)` para camas decorativas y funcionales (79.7% opaca); mesa completa `(96,1728,96,96)` (60.2% opaca); puerta de madera `(336,384,48,48)` (27.3% opaca, con transparencia exterior).
- La cama funcional de `InteractableProp` oculta los placeholders y usa el mismo sprite completo de cama que los elementos decorativos; las etiquetas se mantienen por encima del sprite.
- Las ocho casas crean un `Sprite2D` de salida con filtrado nearest y `z_index = 0`, situado en `ExitDoor`; se oculta su rectángulo placeholder. Se mantienen las áreas de interacción y la lógica de salida.
- Corrección de orden de dibujo en interiores: `Backdrop` está en `z_index = -10`, y el `TileMapLayer` del suelo, visible y rellenado para el tamaño completo de cada habitación, queda en `z_index = -5`. Los sprites/texturas de paredes, alfombras, camas, mesas, plantas y salidas están visibles en `z_index = 0`, por encima del fondo y del suelo.
- Ajuste adicional de prioridad de dibujo: los elementos interiores generados usan z absoluto (`z_as_relative = false`) y `z_index = 0`; Player y NPCs se sitúan en z-index 2 para quedar por encima de la decoración.
- El problema de las salas vacías era una coordenada de atlas transparente (`(0, 8)`) usada para suelo y paredes, además de coordenadas de mobiliario que apuntaban a zonas vacías. Se reemplazaron por regiones inspeccionadas con píxeles reales, incluidas las camas de `Interiors_free_48x48.png`.
- Smoke test de interiores: **107 comprobaciones y 0 fallos** en las ocho casas; se verificaron mosaicos de suelo cargados, texturas visibles de paredes/muebles, camas y planta, además de mantener los cuerpos de colisión.
- Validación visual de camas, mesas y puertas: smoke test temporal sobre las ocho casas confirmó regiones válidas y sprites visibles en z=0, placeholders de salida ocultos y las texturas compartidas aplicadas; 0 fallos.
- Validación de limpieza exterior: smoke test temporal sobre los cinco mapas confirmó los placeholders de todas las puertas/portales ocultos, sus áreas y colisiones activas, etiquetas presentes y ausencia de la celda decorativa dispersa; 0 fallos.
- Señalización de fronteras: smoke test temporal validó los 10 portales en cinco mapas, con conexión de camino, umbral 2×2, dos postes de valla, cartel de madera y `EnvironmentDetails` oculto; 0 fallos.
- Smoke test de capas interiores: **174 comprobaciones y 0 fallos** en las ocho casas, incluyendo visibilidad del suelo, celdas dibujadas, orden estricto frente a Backdrop y alfa opaco del píxel central del tile de suelo.
- Revalidación de orden z: **235 comprobaciones y 0 fallos** en las ocho escenas interiores, verificando el z-index y visibilidad del suelo, sprites decorativos, cama funcional, Player y NPCs.
- Smoke test de atlas/sprites interiores: **267 comprobaciones y 0 fallos**, con porcentajes alfa, z-index, opacidad/modulación, posiciones dentro de cada habitación y visibilidad de la cama funcional.
- Validación final después del cambio de capas: `timeout 30s flatpak run org.godotengine.Godot --headless --path /home/pedro/rpg-multimedia --editor --quit` terminó con código 0; el panel de problemas no detectó errores en las ocho escenas ni en `interior_scene.gd`.
- Validación de Fase Visual 2: el smoke test temporal registró **105 comprobaciones y 0 fallos**. Se comprobaron los cinco mapas, `Ground` y tamaño exacto, estilos asignados, TileMapLayers pobladas, existencia de la capa física, fachadas y posiciones intactas de los elementos críticos.
- Validación rápida solicitada: `timeout 30s flatpak run org.godotengine.Godot --headless --path /home/pedro/rpg-multimedia --editor --quit` terminó con código 0, sin errores ni warnings de recursos rotos.
- Sustitución visual de enemigos: smoke test temporal verificó los cinco nombres y recursos, portraits y sprites de mapa opacos, placeholders ocultos, paneles de combate, estadísticas/ataques/recompensas intactos y reconocimiento de los cinco IDs persistidos; 0 fallos.
- Revalidación de retratos: 20 comprobaciones confirmaron los cinco sprites de mapa, retratos de combate visibles con tintes configurados y placeholders ocultos; 0 fallos.
- Validación final posterior a la limpieza: el comando anterior, limitado a 30 segundos, volvió a terminar con código 0; el panel de problemas tampoco detectó errores en `exterior_visuals.gd` ni en las cinco escenas exteriores.
- Fase Visual 2 integra `assets/Serene_Village_48x48.png` (912×2160; cuadrícula de 19×45 celdas de 48×48) mediante `resources/exterior_tileset.tres`. Sus fuentes de atlas separan tiles visuales y tiles con colisión; las cuatro capas reutilizables se declaran en `scenes/exterior_visuals.tscn` y se rellenan desde `scripts/exterior_visuals.gd`.
- Los cinco mapas mantienen sus tamaños de referencia (Valle 2400×1800; Norte/Oeste/Noreste 1800×1400; Este 2000×1400) y conservan las posiciones existentes de spawn, NPCs, enemigos, puertas, portales y cofres. Los nuevos gráficos de terreno, caminos, fachadas y carteles se añaden sin eliminar la lógica/collisiones asociadas a los placeholders.
- Carga del proyecto en Godot 4.7.2 headless tras añadir las cinco zonas y las ocho casas.
- Ejecución del juego sin errores de parseo ni errores de script.
- Smoke test temporal de la octava iteración: 61 comprobaciones, 0 fallos.
  - Registro en `SceneManager` de las cinco escenas exteriores y los spawns por defecto de Oeste y Noreste.
  - Configuración y viaje de los enlaces Valle–Oeste, Norte–Noreste y Noreste–Este, incluyendo retornos y posiciones de llegada.
  - Entrada/salida de Casa de las Ruinas y Refugio de la Cumbre, cada una regresando a su exterior.
  - NPC Erudito Kael y Vigía Soren presentes en sus interiores.
  - Descanso en la cama del refugio restaura la HP completa.
  - Los cofres `west_chest_1` y `northeast_chest_1` quedan abiertos y conservan ese estado al reconstruir la zona.
  - Los enemigos `west_enemy_1` y `northeast_boss_1` derrotados no reaparecen al reconstruir sus zonas.
  - El smoke test comprobó la persistencia en estado de sesión y el cambio de escenas; no escribió ni recargó un archivo de guardado y no ejecutó combates interactivos.
- Smoke test temporal de la sexta iteración con 69 comprobaciones:
  - Nueva partida en `world.tscn`, zona “Ruta Inicial”, cámara 2400×1800 y spawn `(260, 900)`.
  - `PortalNorth` → `north_zone.tscn`, cámara 1800×1400, spawn `(900, 1210)` fuera del portal de retorno.
  - `PortalSouth` → `world.tscn`, spawn `(1200, 160)`.
  - `PortalEast` → `east_zone.tscn`, cámara 2000×1400, spawn `(170, 700)`.
  - `PortalWest` → `world.tscn`, spawn `(2230, 900)`.
  - `last_exterior_scene` se actualiza al viajar y permanece correcto dentro de cada casa.
  - Entrada y salida de `north_house1`, `east_house1` y `east_house2`, volviendo siempre a su exterior y a la puerta correcta.
  - `north_enemy_1` derrotado no reaparece al volver a la Zona Norte.
  - Guardado dentro de `north_house1`: JSON v4, `last_exterior_scene = north_zone.tscn`.
  - **Continuar** redirige a la casa guardada y, al salir, vuelve a la Zona Norte.
  - Guardado v3 antiguo sin `last_exterior_scene`: se asume el valle y la salida vuelve a `world.tscn`.
  - Las casas nuevas se marcan como interior y muestran su nombre de zona correcto.
  - El combatiente compartido sigue siendo la misma instancia que `GameState.player_data`.
- Smoke test temporal de la iteración de progresión con 63 comprobaciones:
  - EXP sin subida de nivel y conservación del exceso.
  - Subida de nivel con requisito ×1.5, mejoras de Vida/Ataque/Defensa y curación al máximo.
  - Varias subidas de nivel con una sola recompensa.
  - Mensaje de victoria con EXP ganada, nivel nuevo y mejoras.
  - Etiquetas y barras del perfil y de la pestaña Equipo.
  - Guardado v5 con `level`, `current_exp`, `exp_to_next_level`, `max_hp`, `attack` y `defense`.
  - Carga de un guardado v4 sin estadísticas usando los valores base.
  - Lectura de un archivo v4 real mediante `SaveSystem.load_game()`.
  - `reset_for_new_game()` devuelve al Héroe a nivel 1, 0 EXP, estadísticas base y HP completa.
- Validación de la novena iteración:
  - Godot 4.7.2 abre/importa el proyecto en modo headless con `--editor --quit`.
  - El smoke test temporal obtuvo **26 comprobaciones y 0 fallos**.
  - Lía ofrece reclutamiento, se añade una sola vez y cambia su diálogo después de unirse.
  - La interfaz de Inventario presenta el selector Héroe/Lía y la poción cura al objetivo escogido.
  - El combate muestra a ambos aliados, procesa su turno secuencialmente y reparte EXP al vencer.
  - El enemigo ataca a un aliado vivo, el equipo continúa si queda un miembro vivo y solo pierde cuando todos caen.
  - El guardado v6 incluye los stats y HP de cada miembro y se restaura con el progreso de Lía.
  - Un guardado v5 válido se acepta y restaura solo al Héroe; Nueva Partida deja un equipo de un miembro y `companion_joined = false`.
  - El test restauró el archivo de guardado de usuario previo (o retiró el archivo temporal si no existía).
- Validación de la décima iteración:
  - El smoke test temporal obtuvo **38 comprobaciones y 0 fallos**.
  - La pestaña Misión presenta el objetivo y el checklist; hablar con el Guía, reclutar a Lía y derrotar guardianes actualiza el estado esperado.
  - Los cofres `north_chest_1` y `east_chest_1` entregan sus objetos y persisten como abiertos.
  - El guardado v7 almacena el progreso del Guía y mantiene compatibilidad con los formatos anteriores.
  - Con los cinco guardianes derrotados, el diálogo final del Guía lleva a `victory_screen.tscn`; desde allí se vuelve al título.
  - La pantalla final cuenta únicamente los seis IDs de cofre definidos por el juego para mostrar `X/6`.
- Validación de la undécima iteración (Fase Visual 1):
  - El inventario por `Image.load_from_file()` identificó entonces 39 PNG bajo `assets/Characters_free/` y `assets/Interiors_free/` (33 y 6 respectivamente); Fase Visual 2 añadió el atlas exterior, para un total actual de 40. No existen las rutas literales `assets/characters/` ni `assets/tilesets/`.
  - Se comprobaron los tamaños exactos de las hojas y se generaron regiones correctas; las hojas modernas de Adam/Alex/Amelia/Bob son 384×224, sus hojas idle 64×32 y sus tiras de movimiento 384×32.
  - Los atlas de interiores de 48×48 miden 768×4272 y 816×1104; el TileSet compartido contiene fuentes atlas con celdas de 48×48.
  - Las escenas Player, NPC, diálogo, pausa, combate y los ocho interiores cargaron y sus recursos visuales esperados no fueron nulos.
  - El smoke test no valida orientación artística, encuadre ni legibilidad mediante una sesión gráfica interactiva; esa revisión visual queda pendiente.
  - Los retratos del Héroe y Lía son recortes de atlas de sus sprites (no ilustraciones de busto dedicadas).
- El flujo de título, borrado en dos pasos y Game Over no se modificó en esta iteración; la validación de la quinta iteración sigue aplicando.

**Resultado:** `EXTERIOR_VISUAL_SMOKE checks=105 failures=0` (Fase Visual 2), `SMOKE_RESULT checks=82 failures=0` (Fase Visual 1), `SMOKE_RESULT checks=38 failures=0` (misión, cofres y victoria), `SMOKE_RESULT checks=26 failures=0` (acompañante y combate de equipo), `SMOKE_RESULT checks=61 failures=0` (quinta zona y contenido), `SMOKE_RESULT checks=69 failures=0` (zonas/guardado anterior) y `SMOKE_RESULT checks=63 failures=0` (EXP/estadísticas anteriores).

### Pendiente de validación manual/visual

La validación fue lógica y headless. No se ha realizado una revisión visual interactiva de:

- Legibilidad real de la interfaz en distintas resoluciones.
- Estética y solapamientos de placeholders.
- Sensación de movimiento y cámara.
- Claridad de los minimapas.
- Posible recorte de interiores en ventanas grandes.
- Foco de teclado de las dos confirmaciones del título.
- Aspecto de las pantallas de título y Game Over.

---

## 16. Limitaciones y deuda técnica

### Gráficos y presentación

- El arte implementado es parcial: jugador, NPCs, Guardianes Elementales, retratos, decoración interior y terrenos exteriores usan los packs incluidos; parte de la UI conserva placeholders.
- El jugador tiene animaciones de idle y movimiento en cuatro direcciones; no hay animaciones de ataque o interacción.
- No hay música ni efectos de sonido.
- El fundido de escena funciona en modo gráfico; no se ha revisado su aspecto visual en una sesión interactiva.

### Jugabilidad

- Hay un enemigo fijo por exterior (cinco en total) y no hay reaparición ni encuentros aleatorios.
- El equipo actual admite al Héroe y a Lía; la UI soporta hasta seis miembros, pero el reclutamiento solo contempla a Lía.
- No hay oro, tienda, equipo equipable ni habilidades desbloqueables.
- No hay nivel máximo ni una curva de EXP más allá de `exp_to_next_level * 1.5` y `exp_reward` por enemigo.
- No hay misiones secundarias; la misión principal tiene progreso persistente del Guía y checklist de guardianes.
- Son funcionales las camas de Casa 1 y del Refugio de la Cumbre; las camas decorativas restantes no curan.
- Hay seis cofres: dos en el Valle Central y uno en cada zona exterior restante.
- No hay autoentrada en puertas ni portales; siempre requiere Enter.
- El descanso cura al 100 % sin coste ni límite de uso.

### Guardado

- Una sola ranura de guardado.
- El título permite borrar la partida, pero no hay menú de carga ni selección de ranura.
- **Nueva Partida** borra el guardado anterior tras dos confirmaciones; no hay copia de seguridad.
- No hay confirmación antes de sobrescribir al guardar desde la pausa.
- No hay guardado automático.
- No se guardan estados de NPCs, muebles o misiones porque no existen.
- Se guardan HP, nivel, EXP y estadísticas de todos los miembros actuales del equipo.
- Los enemigos solo persisten como “derrotado/no derrotado”.
- Los cofres solo persisten como “abierto/cerrado”.

### Interfaz

- Los minimapas exteriores son esquemáticos, estáticos y distintos por zona; no representan con exactitud casas, obstáculos ni portales.
- El minimapa interior es genérico, no representa la distribución exacta de cada casa.
- Falta validar en modo gráfico la legibilidad de retratos, animaciones, atlas de interiores y fundido a distintas resoluciones.
- Falta revisar de forma interactiva la composición de los cinco mapas con las nuevas variantes del tileset.
- No hay controles táctiles ni adaptación específica para móvil.
- No hay pantalla de carga entre escenas.

### Proyecto

- El directorio no es un repositorio Git.
- No hay `export_presets.cfg` ni configuración de exportación.
- No hay pruebas automatizadas permanentes; el smoke test se eliminó tras la validación.
- En algunas ejecuciones headless aparece un aviso no bloqueante sobre el UID de `icon.svg`; Godot usa la ruta textual y el juego funciona.

---

## 17. Próximos pasos recomendados

### Prioridad alta

1. **Gestión de partidas**
   - Varias ranuras.
   - Menú de cargar/guardar.
   - Confirmación de sobrescritura.
   - Nueva partida sin borrar el guardado anterior (modo alternativo).

2. **Más contenido de mundo**
   - Más enemigos con IDs únicos.
   - Encuentros aleatorios o patrullas.
   - Objetos recogibles en el suelo y botín variable.

3. **Más interacciones**
   - Camas funcionales en Casa 2 y Casa 3.
   - Armarios, mesas y otros muebles interactuables.
   - NPCs con diálogos condicionados por progreso.

### Prioridad media

4. **Progresión**
   - Habilidades desbloqueables.
   - Equipo y objetos equipables.
   - Coste o límite para descansar en la cama.
   - Nivel máximo y curva de EXP configurable.

5. **Audio y animación**
   - Música de título, exterior e interiores.
   - Efectos de pasos, puertas, cofres, diálogo y combate.
   - Animaciones de ataque, interacción y expresiones.

6. **Pulido de UI**
   - Ajustes de foco y navegación con gamepad.
   - Revisión de legibilidad en distintas resoluciones.

### Prioridad baja

7. **Pulido visual**
   - Refinar los sprites de Guardianes Elementales y sustituir placeholders restantes de la interfaz.
   - Revisar orientación, recortes y composición de sprites/tiles en el juego gráfico.
   - Fondos y decoración definitivos.

8. **Compatibilidad**
   - Soporte de gamepad.
   - Controles táctiles.
   - Pruebas en distintas resoluciones.

9. **Calidad**
   - Suite de tests automatizados.
   - Exportación para Linux/Windows.
   - Control de versiones con Git.

---

## 18. Cómo ejecutar y probar

### Ejecutar

1. Abrir el proyecto en Godot 4.7.2.
2. Pulsar `F5`.
3. La escena principal es `res://scenes/title_screen.tscn`.

### Recorrido de prueba recomendado

1. En el título, comprobar que **Continuar** está deshabilitado sin guardado.
2. Pulsar **Nueva Partida**.
3. Mover al jugador con WASD; abrir el cofre de `(600, 780)` y comprobar el objeto y el mensaje.
4. Hablar con el Guía del Valle.
5. Entrar en Casa 1, descansar en la cama y salir.
6. Entrar en Casa 2 y hablar con Mira; entrar en Casa 3 y hablar con Bruno y Lía.
7. Aceptar que Lía se una; volver a hablar con ella y comprobar el diálogo actualizado.
8. Abrir pausa, revisar las tarjetas del Héroe y Lía, usar una poción seleccionando a Lía y guardar.
9. Volver al título desde la pausa y comprobar que **Continuar** está activo.
10. Desde el valle, usar `PortalNorth` y comprobar la Zona Norte, su cámara y el spawn fuera del portal.
11. Hablar con Iara, entrar y salir de la Casa del Norte y comprobar que se vuelve a la Zona Norte.
12. Derrotar a Piroguardia Ignis y confirmar que no reaparece al salir y volver.
13. Volver con `PortalSouth`, usar `PortalEast` y comprobar la Zona Este.
14. Hablar con Luma y Tavi, entrar y salir de ambas casas y derrotar al Vigía de la Marea.
15. Guardar y continuar para comprobar que `party` restaura a ambos aliados, incluyendo nivel, EXP y HP.
16. Cerrar el juego y volver a abrirlo: **Continuar** debe restaurar la partida, incluida la zona, la casa y el equipo guardados.
17. Empezar **Nueva Partida** con guardado y comprobar las dos confirmaciones, el borrado y que Lía ya no está en el equipo.
18. Perder un combate con todo el equipo a 0 HP para comprobar Game Over y la carga del último guardado.

### Empezar de cero

Desde el título, **Nueva Partida** borra la partida anterior tras dos confirmaciones.

También se puede borrar a mano:

```text
user://savegame.save
```

Desde el editor:

**Proyecto > Abrir carpeta de datos de usuario**

---

## 19. Inventario de archivos

### Scripts

```text
scripts/attack_data.gd
scripts/battler_data.gd
scripts/battle_scene.gd
scripts/dialog_option.gd
scripts/dialog_ui.gd
scripts/door_trigger.gd
scripts/element_types.gd
scripts/enemy_overworld.gd
scripts/exterior_visuals.gd
scripts/exterior_scene.gd
scripts/game_state.gd
scripts/interior_scene.gd
scripts/item_data.gd
scripts/npc.gd
scripts/pause_menu.gd
scripts/player.gd
scripts/save_system.gd
scripts/scene_manager.gd
scripts/title_screen.gd
scripts/game_over.gd
scripts/victory_screen.gd
scripts/interactable_prop.gd
scripts/world.gd
```

### Escenas

```text
scenes/battle_scene.tscn
scenes/dialog_ui.tscn
scenes/door_trigger.tscn
scenes/east_house1.tscn
scenes/east_house2.tscn
scenes/east_zone.tscn
scenes/enemy_overworld.tscn
scenes/exterior_visuals.tscn
scenes/game_over.tscn
scenes/house1.tscn
scenes/house2.tscn
scenes/house3.tscn
scenes/interactable_prop.tscn
scenes/north_house1.tscn
scenes/north_zone.tscn
scenes/northeast_house1.tscn
scenes/northeast_zone.tscn
scenes/npc.tscn
scenes/pause_menu.tscn
scenes/player.tscn
scenes/title_screen.tscn
scenes/victory_screen.tscn
scenes/west_house1.tscn
scenes/west_zone.tscn
scenes/world.tscn
```

### Recursos

```text
resources/attack_agua.tres
resources/attack_electrico.tres
resources/attack_fuego.tres
resources/attack_planta.tres
resources/enemy_battler.tres
resources/enemy_battler_east.tres
resources/enemy_battler_north.tres
resources/enemy_battler_northeast.tres
resources/enemy_battler_west.tres
resources/item_pocion.tres
resources/item_superpocion.tres
resources/exterior_tileset.tres
resources/interior_tileset.tres
resources/player_battler.tres
resources/portrait_hero.tres
resources/portrait_lia.tres
resources/ui_theme.tres
```

### Assets visuales y recortes verificados

Las rutas pedidas originalmente como `assets/characters/` y `assets/tilesets/` no existen en este proyecto. Los personajes e interiores están bajo `assets/Characters_free/` y `assets/Interiors_free/`; el atlas exterior está en la raíz de `assets/`. Se enumeraron los PNG de los packs de personajes/interiores y se comprobaron las dimensiones con `Image.load_from_file()` en Godot. El proyecto ahora contiene **40 PNG**:

| Archivos | Dimensiones |
|---|---:|
| `Characters_free/{Adam,Alex,Amelia,Bob}_16x16.png` | 384×224 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_idle_16x16.png` | 64×32 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_idle_anim_16x16.png` | 384×32 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_run_16x16.png` | 384×32 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_phone_16x16.png` | 144×32 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_sit3_16x16.png` | 192×32 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_sit_16x16.png` | 384×32 cada hoja |
| `Characters_free/{Adam,Alex,Amelia,Bob}_sit2_16x16.png` | 384×32 cada hoja |
| `Characters_free/RPGMAKERMV/Characters_MV.png` | 576×768 |
| `Interiors_free/16x16/Interiors_free_16x16.png` | 256×1424 |
| `Interiors_free/16x16/Room_Builder_free_16x16.png` | 272×368 |
| `Interiors_free/32x32/Interiors_free_32x32.png` | 512×2848 |
| `Interiors_free/32x32/Room_Builder_free_32x32.png` | 544×736 |
| `Interiors_free/48x48/Interiors_free_48x48.png` | 768×4272 (16×89 tiles) |
| `Interiors_free/48x48/Room_Builder_free_48x48.png` | 816×1104 (17×23 tiles) |
| `Serene_Village_48x48.png` | 912×2160 (19×45 tiles de 48×48) |

#### Integración visual

- `player.tscn` usa `AnimatedSprite2D` con ocho animaciones (`idle_down/up/left/right` y `walk_down/up/left/right`). Los frames de Alex son 16×32, se muestran con escala 3× (48×96), nearest filtering y alineación de pies con la colisión 48×48.
- `npc.gd` recibe `sprite_texture` y `sprite_region`; `npc.tscn` muestra un `Sprite2D` nearest-filtered y conserva etiqueta/prompt. Los nueve NPCs usan regiones de cuerpo completo de 48×96 de `Characters_MV.png`.
- Los retratos reutilizables son `AtlasTexture`: Alex para el Héroe y Amelia para Lía. Se muestran en el perfil de pausa, tarjetas del equipo, combate y diálogo si el hablante entrega retrato.
- `interior_tileset.tres` contiene los atlas de 48×48. `InteriorScene` usa el tile de madera opaco `(4,11)` de `Room_Builder_free_48x48.png`, azulejo claro `(4,7)` para paredes, región AtlasTexture para camas y alfombras, y añade una planta. Mantiene los nodos de colisión, descanso, NPCs y puertas.
- `exterior_tileset.tres` usa `Serene_Village_48x48.png` con tamaño de celda 48×48 y fuentes separadas para gráficos y colisión. Los tiles seleccionados incluyen hierba, tierra, arena, agua, roca, acantilado, árbol, flor, seta, valla y cartel.
- `exterior_visuals.tscn` aporta las cuatro capas TileMap reutilizables; el script `exterior_visuals.gd` rellena suelos/caminos, coloca decoración y carteles, aplica variantes de tejado rojo/verde/azul y oculta los placeholders visuales antiguos.
- La animación de transición crea una capa negra interna de `SceneManager` y usa 0,15 s para el fundido; headless conserva el cambio inmediato.

### Documentación

```text
plan_1.md
plan_2.md
plan3.md
plan4.md
estado actual del juego.md
```

---

## 20. Conclusión

El juego ya demuestra el ciclo de partida completo:

```text
Título → Nueva Partida / Continuar → explorar → viajar entre zonas →
hablar y reclutar a Lía → entrar en casas → abrir cofres → descansar →
gestionar el equipo y el inventario → guardar → combatir en equipo →
ganar EXP y subir de nivel → cargar partida o volver al título
```

La base técnica es sólida para seguir creciendo: estado global centralizado, transiciones desacopladas, guardado versionado, progresión visible, señales para la interfaz y escenas reutilizables. El siguiente salto de calidad debería centrarse en **gestión de partidas**, **contenido interactivo**, **habilidades/equipo** y **presentación visual/audio**.

---

# 21. Estructura de directorios y responsabilidades

Esta sección funciona como guía rápida de navegación y modificación del proyecto, en el estilo de un `AGENTS.md`: qué hay en cada carpeta, qué hace cada archivo y qué reglas conviene respetar al tocarlo.

## 21.1 Árbol de directorios

```text
rpg-multimedia/
├── .editorconfig                  # Reglas de formato del editor
├── .godot/                        # Caché generada por Godot (no editar)
├── assets/
│   ├── Characters_free/           # 33 PNG; hojas Adam, Alex, Amelia, Bob y RPG Maker MV
│   ├── Interiors_free/            # 6 PNG; atlas de interiores de 16×16, 32×32 y 48×48
│   └── Serene_Village_48x48.png  # Atlas exterior 912×2160, tiles de 48×48
├── icon.svg                       # Icono del proyecto
├── icon.svg.import                # Metadatos de importación generados (no editar)
├── project.godot                  # Configuración, autoloads, input y render
├── plan_1.md                      # Plan de la cuarta iteración
├── plan_2.md                      # Plan de la quinta iteración
├── plan3.md                       # Plan de la sexta iteración (tres zonas exteriores)
├── plan4.md                       # Plan de la séptima iteración (EXP y estadísticas)
├── estado actual del juego.md      # Este documento
│
├── resources/                     # Recursos de datos reutilizables (.tres)
│   ├── attack_agua.tres
│   ├── attack_electrico.tres
│   ├── attack_fuego.tres
│   ├── attack_planta.tres
│   ├── companion_lia.tres
│   ├── enemy_battler.tres
│   ├── enemy_battler_east.tres
│   ├── enemy_battler_jramon.tres
│   ├── enemy_battler_north.tres
│   ├── enemy_battler_northeast.tres
│   ├── enemy_battler_west.tres
│   ├── exterior_tileset.tres
│   ├── item_pocion.tres
│   ├── item_superpocion.tres
│   ├── interior_tileset.tres
│   ├── player_battler.tres
│   ├── portrait_hero.tres
│   ├── portrait_lia.tres
│   └── ui_theme.tres
│
├── scenes/                        # Escenas (.tscn)
│   ├── battle_scene.tscn
│   ├── dialog_ui.tscn
│   ├── exterior_visuals.tscn
│   ├── door_trigger.tscn
│   ├── east_house1.tscn
│   ├── east_house2.tscn
│   ├── east_zone.tscn
│   ├── enemy_overworld.tscn
│   ├── game_over.tscn
│   ├── house1.tscn
│   ├── house2.tscn
│   ├── house3.tscn
│   ├── interactable_prop.tscn
│   ├── north_house1.tscn
│   ├── north_zone.tscn
│   ├── northeast_house1.tscn
│   ├── northeast_zone.tscn
│   ├── npc.tscn
│   ├── pause_menu.tscn
│   ├── player.tscn
│   ├── title_screen.tscn
│   ├── west_house1.tscn
│   ├── west_zone.tscn
│   ├── victory_screen.tscn
│   └── world.tscn
│
└── scripts/                       # Scripts GDScript (.gd)
	├── attack_data.gd
	├── battler_data.gd
	├── battle_scene.gd
	├── dialog_option.gd
	├── dialog_ui.gd
	├── door_trigger.gd
	├── element_types.gd
	├── enemy_overworld.gd
	├── exterior_visuals.gd
	├── exterior_scene.gd
	├── game_over.gd
	├── game_state.gd
	├── interactable_prop.gd
	├── interior_scene.gd
	├── item_data.gd
	├── npc.gd
	├── pause_menu.gd
	├── player.gd
	├── save_system.gd
	├── scene_manager.gd
	├── title_screen.gd
	├── victory_screen.gd
	└── world.gd
```

> Los archivos `*.gd.uid`, `*.import` y la carpeta `.godot/` son generados por Godot. No deben editarse a mano ni borrarse sin motivo. Los `.uid` ayudan a mantener referencias estables entre recursos.

## 21.2 Archivos raíz

| Archivo | Función | Cuándo tocarlo |
|---|---|---|
| `project.godot` | Configuración global: nombre, escena principal, autoloads, input, render y física. | Al añadir autoloads, acciones de input o cambiar el renderizador. |
| `icon.svg` | Icono del proyecto. Los retratos de combate/perfil usan AtlasTexture. | Al sustituir el arte provisional. |
| `icon.svg.import` | Configuración de importación generada por Godot. | No editar manualmente. |
| `.editorconfig` | Convenciones de formato compartidas. | Al cambiar reglas de estilo del equipo. |
| `assets/` | Packs de personajes/interiores y atlas Serene Village para exteriores; sin música ni efectos de sonido. | Al incorporar arte o audio definitivo. |
| `plan_1.md` | Diseño aprobado de la cuarta iteración. | Solo como referencia histórica. |
| `plan_2.md` | Diseño aprobado de la quinta iteración. | Solo como referencia histórica. |
| `plan3.md` | Diseño aprobado de la sexta iteración (tres zonas exteriores). | Solo como referencia histórica. |
| `plan4.md` | Diseño aprobado de la séptima iteración (EXP y estadísticas). | Solo como referencia histórica. |
| `estado actual del juego.md` | Documento vivo del estado técnico y funcional. | Al añadir sistemas, contenido o limitaciones relevantes. |

## 21.3 Carpeta `resources/`

| Recurso | Tipo | Contenido / función |
|---|---|---|
| `player_battler.tres` | `BattlerData` | Héroe: nivel 1, 0/50 EXP, 100 HP, ataque 16, defensa 10, tipo Fuego y cuatro ataques. |
| `companion_lia.tres` | `BattlerData` | Lía: tipo Agua, nivel 1, 90 HP, ataque 14, defensa 12 y ataques Agua/Planta/Eléctrico; se duplica al reclutar. |
| `enemy_battler.tres` | `BattlerData` | Guardián del Bosque: 85 HP, ataque 14, defensa 8, 40 EXP, tipo Planta; sprite/retrato atlas 48×96 con tinte verde. |
| `enemy_battler_north.tres` | `BattlerData` | Piroguardia Ignis: 95 HP, ataque 16, defensa 10, 60 EXP, tipo Fuego; frame Bob 16×32 escalado 3×. |
| `enemy_battler_east.tres` | `BattlerData` | Vigía de la Marea: 100 HP, ataque 15, defensa 11, 70 EXP, tipo Agua; frame Adam 16×32 escalado 3×. |
| `enemy_battler_west.tres` | `BattlerData` | Centinela Voltaico: 105 HP, ataque 17, defensa 11, 75 EXP, tipo Eléctrico; sprite/retrato atlas 48×96 tintado sutilmente. |
| `enemy_battler_northeast.tres` | `BattlerData` | Coloso Elemental: 140 HP, ataque 20, defensa 13, 120 EXP, tipo Fuego; sprite/retrato atlas 48×96 ampliado 1,2× y tinte cálido. |
| `enemy_battler_jramon.tres` | `BattlerData` | J.Ramón: 200 HP, ataque 24, defensa 16, 200 EXP, tipo Fuego; sprite y retrato frontal de 48×96. |
| `attack_fuego.tres` | `AttackData` | Llama de Éter: poder 18, tipo Fuego. |
| `attack_agua.tres` | `AttackData` | Marea Celeste: poder 18, tipo Agua. |
| `attack_planta.tres` | `AttackData` | Cólera Silvana: poder 18, tipo Planta. |
| `attack_electrico.tres` | `AttackData` | Lanza Fulminante: poder 18, tipo Eléctrico. |
| `item_pocion.tres` | `ItemData` | Poción: `item_id = "pocion"`, cura 30 HP, cantidad inicial 3. |
| `item_superpocion.tres` | `ItemData` | Superpoción: `item_id = "superpocion"`, cura 60 HP, cantidad inicial 1. |
| `ui_theme.tres` | `Theme` | Estilos de panel, botones, foco, deshabilitado y barras de progreso. |
| `exterior_tileset.tres` | `TileSet` | Atlas Serene Village con celdas 48×48, fuente visual y fuente con PhysicsLayer para agua, acantilados, árboles y rocas. |

### Reglas de recursos

- Los `.tres` son datos editables desde el inspector o por texto.
- `BattlerData.current_hp` usa `-1` como “HP completa”.
- `BattlerData.exp_reward` solo se usa en enemigos; la progresión del héroe se controla con `level`, `current_exp` y `exp_to_next_level`.
- Los objetos deben tener un `item_id` estable porque se serializa en el guardado.
- Si se cambia el esquema de un recurso guardado, revisar `save_system.gd` y `game_state.gd`.

## 21.4 Carpeta `scenes/`

| Escena | Script raíz | Función |
|---|---|---|
| `title_screen.tscn` | `title_screen.gd` | Pantalla de título con Nueva Partida, Continuar, Salir y confirmaciones de borrado. |
| `game_over.tscn` | `game_over.gd` | Pantalla de derrota con carga del último guardado o vuelta al título. |
| `victory_screen.tscn` | `victory_screen.gd` | Pantalla final con resumen del equipo, guardianes y cofres; vuelve al título. |
| `world.tscn` | `world.gd` | Valle Central de 2400×1800. Contiene suelo, caminos, muros, obstáculos, tres casas, puertas, dos cofres, jugador, NPC, enemigo y portales a Norte/Este/Oeste. |
| `north_zone.tscn` | `exterior_scene.gd` | Zona Norte de 1800×1400: bosque/montaña, Casa del Norte, portales Sur/Este, jugador y enemigo. |
| `east_zone.tscn` | `exterior_scene.gd` | Zona Este de 2000×1400: costa/pradera, dos casas, portales Oeste/Norte, jugador y enemigo. |
| `west_zone.tscn` | `exterior_scene.gd` | Ruinas Antiguas de 1800×1400: restos de piedra, Casa de las Ruinas, portal al Valle, cofre y Centinela Voltaico. |
| `northeast_zone.tscn` | `exterior_scene.gd` | Cumbre Tempestuosa de 1800×1400: cresta, refugio, portales a Norte/Este, cofre y Coloso Elemental. |
| `exterior_visuals.tscn` | `exterior_visuals.gd` | Capa visual común con GroundLayer, PathsLayer, DecorLayer y CollisionLayer. Se instancia en las cinco escenas exteriores. |
| `house1.tscn` | `interior_scene.gd` | Interior de 640×480 sin NPC, con cama funcional, mesa y salida. |
| `house2.tscn` | `interior_scene.gd` | Interior de 640×480 con Mira y salida. |
| `house3.tscn` | `interior_scene.gd` | Interior de 800×600 con Bruno, Lía reclutable mediante diálogo y salida. |
| `north_house1.tscn` | `interior_scene.gd` | Interior de 640×480 con Iara y salida; vuelve a `north_zone.tscn`. |
| `east_house1.tscn` | `interior_scene.gd` | Interior de 640×480 con Luma y salida; vuelve a `east_zone.tscn`. |
| `east_house2.tscn` | `interior_scene.gd` | Interior de 640×480 con Tavi y salida; vuelve a `east_zone.tscn`. |
| `west_house1.tscn` | `interior_scene.gd` | Interior de 640×480 con Erudito Kael y salida; vuelve a `west_zone.tscn`. |
| `northeast_house1.tscn` | `interior_scene.gd` | Interior de 640×480 con Vigía Soren, cama funcional y salida; vuelve a `northeast_zone.tscn`. |
| `player.tscn` | `player.gd` | `CharacterBody2D` del jugador con `AnimatedSprite2D`, ocho animaciones, colisión y `Camera2D`. |
| `npc.tscn` | `npc.gd` | NPC reutilizable con `Sprite2D` regional, nombre, diálogo, opciones, interacción y prompt. |
| `enemy_overworld.tscn` | `enemy_overworld.gd` | Enemigo del mapa con `Area2D`, visual, colisión, etiqueta y datos de combate. |
| `door_trigger.tscn` | `door_trigger.gd` | Puerta reutilizable con destino, offset, modo salida y prompt. |
| `interactable_prop.tscn` | `interactable_prop.gd` | Cama o cofre reutilizable con zona de interacción, prompt y estado abierto. |
| `dialog_ui.tscn` | `dialog_ui.gd` | Interfaz de diálogo en capa 10. |
| `pause_menu.tscn` | `pause_menu.gd` | Menú de pausa en capa 30 con `process_mode = ALWAYS`. |
| `battle_scene.tscn` | `battle_scene.gd` | Interfaz de combate por turnos. |

### Nodos clave de `world.tscn`

```text
World
├── Ground
├── EnvironmentDetails
├── Houses
│   ├── House1
│   ├── House2
│   ├── House3
│   ├── DoorHouse1
│   ├── DoorHouse2
│   └── DoorHouse3
├── Chests
│   ├── WorldChestPocion
│   └── WorldChestSuperpocion
├── Portals
│   ├── PortalNorth
│   ├── PortalEast
│   └── PortalWest
├── Walls
├── Player
├── NPC
├── EnemyOverworld
├── DialogUI
└── PauseMenu
```

### Nodos clave de `north_zone.tscn`

```text
NorthZone
├── Ground
├── EnvironmentDetails
├── Walls
├── Houses
│   ├── NorthHouse1
│   └── DoorNorthHouse1
├── Portals
│   ├── PortalSouth
│   └── PortalEast
├── Player
├── EnemyOverworld (north_enemy_1)
├── DialogUI
└── PauseMenu
```

### Nodos clave de `east_zone.tscn`

```text
EastZone
├── Ground
├── EnvironmentDetails
├── Walls
├── Houses
│   ├── EastHouse1
│   ├── DoorEastHouse1
│   ├── EastHouse2
│   └── DoorEastHouse2
├── Portals
│   ├── PortalWest
│   └── PortalNorth
├── Player
├── EnemyOverworld (east_enemy_1)
├── DialogUI
└── PauseMenu
```

### Nodos clave de las zonas nuevas

```text
WestZone
├── Ground
├── EnvironmentDetails
├── Walls
├── Houses (WestHouse1, DoorWestHouse1)
├── Chests (WestChest1)
├── Portals (PortalEast)
├── Player
├── EnemyOverworld (west_enemy_1)
├── DialogUI
└── PauseMenu

NortheastZone
├── Ground
├── EnvironmentDetails
├── Walls
├── Houses (NortheastHouse1, DoorNortheastHouse1)
├── Chests (NortheastChest1)
├── Portals (PortalWest, PortalSouth)
├── Player
├── EnemyOverworld (northeast_boss_1)
├── DialogUI
└── PauseMenu
```

### Nodos clave de los interiores

```text
HouseN
├── Backdrop
├── Ground
├── FloorDetails
├── Walls
├── Furniture
├── NPCs (según la casa; incluye a Erudito Kael y Vigía Soren)
├── Player
├── ExitDoor
├── DialogUI
└── PauseMenu
```

## 21.5 Carpeta `scripts/`

| Script | Clase / autoload | Función | Depende de |
|---|---|---|---|
| `title_screen.gd` | `TitleScreen` | Título, Continuar, Salir y borrado del guardado con dos confirmaciones. | `GameState`, `SaveSystem`, `SceneManager` |
| `game_over.gd` | `GameOverScreen` | Derrota, carga del último guardado y vuelta al título. | `GameState`, `SaveSystem`, `SceneManager` |
| `scene_manager.gd` | `SceneManagerData` / autoload `SceneManager` | Cambio de escenas, retorno, exterior de retorno, spawn pendiente, portales, navegación y fundido gráfico de 0,15 s (omitido headless). | `SceneTree` |
| `game_state.gd` | `GameStateData` / autoload `GameState` | Estado global, ciclo de partida, equipo, misión, inventario, enemigos, cofres y guardado. | `SaveSystem`, `SceneManager`, recursos de objetos |
| `save_system.gd` | `SaveSystem` | Serialización JSON v7, compatibilidad v1–v6, validación, carga y borrado del guardado. | `ItemData` |
| `world.gd` | `World` | Diálogo progresivo del Guía y finalización de la misión principal en el Valle Central. | `ExteriorScene`, `GameState`, `SceneManager` |
| `exterior_scene.gd` | `ExteriorScene` | Lógica común de los cinco exteriores: cámara, contexto, restauración, puertas, portales, props, NPCs, enemigos, combate, diálogos y pausa. | `GameState`, `SceneManager`, `PauseMenu`, `DialogUI`, `BattleScene`, `NPC`, `EnemyOverworld`, `DoorTrigger`, `InteractableProp` |
| `exterior_visuals.gd` | `ExteriorVisuals` | Construcción visual de los mapas exteriores desde el TileSet de 48×48; fachadas, terreno, caminos, vegetación, señales y tiles físicos. | `exterior_tileset.tres`, atlas Serene Village |
| `interior_scene.gd` | `InteriorScene` | Lógica común de las ocho casas: cámara, contexto, suelo y decoración con TileSet, pausa, diálogos, NPCs, camas, cofres y salida. | `GameState`, `SceneManager`, `PauseMenu`, `DialogUI`, `NPC`, `DoorTrigger`, `InteractableProp` |
| `door_trigger.gd` | `DoorTrigger` | Detección del jugador, prompt y emisión de interacción; puerta de casa o portal entre mapas (`is_map_portal`, `portal_spawn`). | `SceneManager` |
| `interactable_prop.gd` | `InteractableProp` | Cama y cofre: proximidad, prompt, diálogo y persistencia del cofre. | `GameState`, `DialogUI`, `ItemData` |
| `player.gd` | `Player` | Movimiento, bloqueo, límites de cámara y animaciones idle/walk en cuatro direcciones. | Ninguna |
| `npc.gd` | `NPC` | Sprite regional configurable, detección de proximidad, prompt, retrato y emisión de diálogo. | `DialogOption` |
| `enemy_overworld.gd` | `EnemyOverworld` | Contacto con el jugador y activación de combate. | `BattlerData` |
| `dialog_ui.gd` | `DialogUI` | Render de diálogo, retrato opcional del hablante, opciones y señales. | `DialogOption` |
| `dialog_option.gd` | `DialogOption` | Recurso con texto de opción y respuesta. | Ninguna |
| `battle_scene.gd` | `BattleScene` | Turnos, retratos del equipo/enemigo opcional, daño, elementos, victoria, EXP y nivel. | `BattlerData`, `AttackData`, `ElementTypes` |
| `battler_data.gd` | `BattlerData` | Datos de combatiente, HP, nivel, EXP, recompensa y progresión. | `AttackData`, `ElementTypes` |
| `attack_data.gd` | `AttackData` | Nombre, poder, tipo y descripción de ataque. | `ElementTypes` |
| `item_data.gd` | `ItemData` | Identificador, nombre, descripción, cantidad y curación. | Ninguna |
| `element_types.gd` | `ElementTypes` | Enum de tipos, nombres, matriz y textos de efectividad. | Ninguna |
| `pause_menu.gd` | `PauseMenu` | Perfil con EXP/estadísticas, mapa, misión, equipo, inventario, guardado y salida al título. | `GameState`, `Player`, `SaveSystem` |
| `victory_screen.gd` | `VictoryScreen` | Resumen final de partida y navegación al título. | `GameState`, `SceneManager` |

## 21.6 Mapa de dependencias

```text
project.godot
├── TitleScreen
│   ├── GameState → start_new_game / continue_game
│   ├── SaveSystem → has_save / has_valid_save / delete_save
│   └── SceneManager
│
├── GameState (autoload)
│   ├── SaveSystem
│   └── SceneManager (autoload)
├── SceneManager (autoload)
│   └── SceneTree.change_scene_to_file
│
├── ExteriorScene (base común)
│   ├── GameState
│   ├── SceneManager
│   ├── Player
│   ├── NPC
│   ├── EnemyOverworld
│   ├── DoorTrigger (casas y portales)
│   ├── InteractableProp
│   ├── DialogUI
│   ├── BattleScene
│   └── PauseMenu
│
├── World (extends ExteriorScene)
├── NorthZone (usa ExteriorScene)
├── EastZone (usa ExteriorScene)
│
├── InteriorScene
│   ├── GameState
│   ├── SceneManager
│   ├── Player
│   ├── NPC
│   ├── DoorTrigger
│   ├── InteractableProp
│   ├── DialogUI
│   └── PauseMenu
│
├── GameOverScreen
│   ├── GameState
│   ├── SaveSystem
│   └── SceneManager
│
└── PauseMenu
	├── GameState
	├── Player
	└── SaveSystem
```

## 21.7 Reglas de modificación

### Al añadir un exterior

1. Crear `scenes/new_zone.tscn` con raíz `Node2D` y script `exterior_scene.gd`.
2. Configurar `player_battler_data`, `zone_name`, `scene_path` y `default_spawn`.
3. Añadir `Ground`, `EnvironmentDetails`, `Walls`, `Player`, `DialogUI` y `PauseMenu`.
4. Registrar la ruta en `SceneManager.EXTERIOR_SCENES` y en `get_exterior_default_spawn()`.
5. Añadir al menos un portal de ida y su portal de vuelta con `is_map_portal` y `portal_spawn`.
6. Añadir el esquema de minimapa de la zona en `pause_menu.gd`.
7. Añadir el spawn y la transición a las pruebas.

### Al añadir una casa nueva

1. Crear `scenes/houseN.tscn` con raíz `Node2D` y script `interior_scene.gd`.
2. Configurar `scene_path`, `zone_name`, `entry_position` y `player_battler_data`.
3. Añadir `Ground`, paredes, decoración, `Player`, `ExitDoor`, `DialogUI` y `PauseMenu`.
4. Añadir una casa visual y una `DoorTrigger` en el exterior correspondiente.
5. Configurar `target_scene` y `spawn_offset` de la puerta exterior; el `ExitDoor` no lleva `target_scene`.
6. Probar que al salir se vuelve al exterior de origen y no siempre a `world.tscn`.

### Al añadir un portal

1. Instanciar `door_trigger.tscn` en el nodo `Portals` del exterior.
2. Configurar `target_scene`, `is_map_portal = true` y `portal_spawn`.
3. Elegir `portal_spawn` fuera del `Area2D` del portal de retorno (88×40) y de los muros.
4. Configurar `prompt_text` como “Viajar a ...”.
5. Crear o actualizar el portal de vuelta en el mapa destino.
6. Probar ida, retorno, cámara, nombre de zona y guardado en la zona.

### Al añadir un NPC

1. Instanciar `npc.tscn` dentro del mundo o de una casa.
2. Configurar `npc_name`, `greeting_text` y `options`.
3. Crear subrecursos `DialogOption` si se quieren opciones.
4. No hace falta conectar señales manualmente: `World` e `InteriorScene` recogen los NPCs recursivamente.

### Al añadir un cofre

1. Instanciar `interactable_prop.tscn` en `world.tscn` o en una casa.
2. Configurar `prop_mode = CHEST`.
3. Asignar un `chest_id` único y estable.
4. Asignar `chest_item` con un `ItemData`.
5. Verificar que el cofre aparece abierto tras cargar si su `chest_id` está en `opened_chests`.
6. No reutilizar `chest_id` entre cofres distintos.

### Al añadir una cama

1. Instanciar `interactable_prop.tscn`.
2. Configurar `prop_mode = BED` y `display_name`.
3. Colocarla con colisión coherente con el mueble.
4. La curación la aplica `GameState.heal_party_full()` al confirmar el diálogo.

### Al añadir un objeto

1. Crear un `.tres` con script `ItemData`.
2. Asignar un `item_id` único y estable.
3. Configurar `item_name`, `description`, `quantity` y `heal_amount`.
4. Si debe aparecer al inicio, añadirlo en `GameState._initialize_starting_inventory()`.
5. Verificar que `SaveSystem.item_from_dict()` conserva todos los campos necesarios.

### Al añadir un enemigo

1. Crear o duplicar un `BattlerData` en `resources/`.
2. Instanciar `enemy_overworld.tscn` en el exterior correspondiente.
3. Asignar un `enemy_id` único.
4. Asignar `enemy_data` y ajustar `exp_reward`.
5. Tener en cuenta que `ExteriorScene._remove_defeated_enemies()` elimina los enemigos marcados como derrotados en cualquier zona.

### Al ajustar la progresión

1. Modificar `BattlerData.gain_exp()` o los valores de subida (`+15` HP, `+3` ataque, `+2` defensa, requisito ×1.5).
2. Ajustar `exp_reward` en los `.tres` de enemigos.
3. Mantener el mensaje de `BattleScene._enter_win_state()` sincronizado con las mejoras reales.
4. Actualizar el perfil y la pestaña Equipo de `pause_menu.gd` si cambian los campos visibles.
5. Revisar el guardado v7 y la compatibilidad con guardados antiguos.
6. Probar EXP sin subida, subida simple, subida múltiple y reset de Nueva Partida (nivel 1, 0 EXP, estadísticas base y HP completa).

### Al modificar el guardado

1. Cambiar `SaveSystem.SAVE_VERSION` si el formato deja de ser compatible.
2. Actualizar `SaveSystem.save_game()` y `SaveSystem.load_game()`.
3. Actualizar `GameState.apply_save_data()` y `GameState.save_game()`.
4. Mantener compatibilidad con versiones anteriores o documentar la ruptura. La versión 4 añadió `last_exterior_scene`, la versión 5 añadió progresión/estadísticas del Héroe, la versión 6 añadió `party` y `companion_joined`, y la versión 7 añadió `talked_to_guide` y `main_mission_completed`. Los guardados v1–v5 sin `party` restauran solo al Héroe; los v1–v6 sin flags de misión inician con ambos en `false`.
5. Probar guardado en los cinco exteriores, en casas de cada exterior y recarga desde cada contexto.
6. Probar que **Continuar** solo se habilita con `has_valid_save()`.

### Al modificar el ciclo de partida

1. Mantener `title_screen.tscn` como `run/main_scene`.
2. No borrar el guardado desde `GameState.start_new_game()`: la decisión vive en la pantalla de título.
3. Respetar las dos confirmaciones antes de llamar a `SaveSystem.delete_save()`.
4. Si el borrado falla, no iniciar la partida.
5. Probar Título → Mundo → Pausa → Título y Game Over → Título.

### Al modificar el menú de pausa

1. Mantener `process_mode = PROCESS_MODE_ALWAYS` en la raíz.
2. Si se renombra un nodo con nombre único (`%Nombre`), actualizar los `@onready` de `pause_menu.gd`.
3. No abrir el menú durante diálogo o combate.
4. Mantener el bloqueo de movimiento, NPCs, puertas, camas y cofres al abrir.
5. Probar apertura/cierre con Escape en mundo y en interiores.
6. Comprobar **Volver al título**, **Sí, salir** y **Seguir jugando**.

## 21.8 Convenciones de código

- Usar tipado estático en variables, parámetros y retornos.
- Preferir señales para comunicar UI, puertas y NPCs.
- Mantener las rutas de escenas como constantes cuando se usen varias veces.
- No llamar a `change_scene_to_file()` directamente desde lógica de juego; usar `SceneManager`.
- No editar `.godot/`, archivos `.uid` ni `.import` manualmente.
- Mantener los `class_name` existentes: son usados por los `.tscn` y por el tipado.
- Los autoloads `GameState` y `SceneManager` son API interna del proyecto.
- Evitar dependencias circulares entre scripts de lógica y UI.
- Refinar los sprites de Guardianes Elementales y sustituir placeholders restantes de UI sin alterar los sistemas funcionales existentes.

## 21.9 Comandos útiles

### Abrir el proyecto

```bash
flatpak run org.godotengine.Godot --path /home/pedro/rpg-multimedia
```

### Validar carga de scripts y escenas en headless

```bash
flatpak run org.godotengine.Godot --headless \
  --path /home/pedro/rpg-multimedia \
  --editor --quit
```

### Ejecutar el juego en headless

```bash
flatpak run org.godotengine.Godot --headless \
  --path /home/pedro/rpg-multimedia \
  --quit-after 180
```

### Abrir la carpeta de datos de usuario

Desde el editor: **Proyecto > Abrir carpeta de datos de usuario**.

Ruta habitual del guardado:

```text
~/.local/share/godot/app_userdata/RPG_Multimedia/savegame.save
```

## 21.10 Dónde tocar cada cosa

| Quiero cambiar... | Archivo(s) principal(es) |
|---|---|
| Velocidad o movimiento del jugador | `scripts/player.gd` |
| Distribución del Valle Central | `scenes/world.tscn` |
| Distribución de la Zona Norte | `scenes/north_zone.tscn` |
| Distribución de la Zona Este | `scenes/east_zone.tscn` |
| Distribución de la Zona Oeste | `scenes/west_zone.tscn` |
| Distribución de la Zona Noreste | `scenes/northeast_zone.tscn` |
| Terreno, fachadas, decoración y señales de exteriores | `scripts/exterior_visuals.gd` + `resources/exterior_tileset.tres` |
| Casas, puertas y cofres del valle | `scenes/world.tscn` |
| Casas y puertas de Norte/Este/Oeste/Noreste | `scenes/north_zone.tscn`, `scenes/east_zone.tscn`, `scenes/west_zone.tscn`, `scenes/northeast_zone.tscn` |
| Contenido de una casa | `scenes/house1.tscn`, `house2.tscn`, `house3.tscn`, `north_house1.tscn`, `east_house1.tscn`, `east_house2.tscn`, `west_house1.tscn`, `northeast_house1.tscn` |
| Pantalla de título y borrado de partida | `scenes/title_screen.tscn` + `scripts/title_screen.gd` |
| Pantalla de Game Over | `scenes/game_over.tscn` + `scripts/game_over.gd` |
| Transiciones y puntos de retorno | `scripts/scene_manager.gd` + `scripts/door_trigger.gd` |
| Portales entre zonas | `scripts/door_trigger.gd` + las cinco escenas exteriores |
| Lógica común de exteriores | `scripts/exterior_scene.gd` |
| Cama o cofre reutilizable | `scenes/interactable_prop.tscn` + `scripts/interactable_prop.gd` |
| Estadísticas del héroe | `resources/player_battler.tres` |
| Nivel, EXP y requisito de subida | `scripts/battler_data.gd` + `resources/player_battler.tres` |
| Recompensa de EXP de enemigos | `resources/enemy_battler*.tres` |
| Estadísticas de los enemigos | `resources/enemy_battler*.tres`, incluido `enemy_battler_jramon.tres` |
| Ataques y tipos | `resources/attack_*.tres` + `scripts/element_types.gd` |
| Daño, turnos y recompensa de EXP | `scripts/battle_scene.gd` |
| Diálogos de NPCs | `.tscn` correspondiente + `scripts/dialog_ui.gd` |
| Inventario y curación | `scripts/game_state.gd`, `scripts/item_data.gd` y recursos de objetos |
| Guardado y carga | `scripts/save_system.gd` + `scripts/game_state.gd` |
| Aspecto del menú de pausa | `scenes/pause_menu.tscn` + `resources/ui_theme.tres` |
| Perfil, barra de EXP y pestaña Equipo | `scenes/pause_menu.tscn` + `scripts/pause_menu.gd` |
| Lógica del menú de pausa y minimapas | `scripts/pause_menu.gd` |
| Enemigos persistentes | `scripts/enemy_overworld.gd` + `scripts/exterior_scene.gd` + `scripts/game_state.gd` |
| Cofres persistentes | `scripts/interactable_prop.gd` + `scripts/game_state.gd` + `scripts/save_system.gd` |

## 21.11 Archivos que no conviene tocar sin contexto

| Archivo / carpeta | Motivo |
|---|---|
| `.godot/` | Caché interna de Godot; se regenera y puede corromperse si se edita. |
| `*.gd.uid` | Identificadores estables de scripts usados por escenas y recursos. |
| `*.import` | Metadatos de importación de assets. |
| `icon.svg.import` | Metadatos del icono; se regeneran al reimportar. |
| `resources/*.tres` con UID | Cambiar UIDs puede romper referencias existentes. |
| `project.godot` | Un cambio incorrecto afecta a autoloads, input y arranque. |

## 21.12 Estado de mantenimiento

- **Código:** funcional y validado en Godot 4.7.2 headless.
- **Contenido:** vertical slice con pantalla de título, Game Over, victoria, cinco exteriores, ocho interiores, nueve NPCs, cinco enemigos, progresión de EXP, dos camas funcionales y seis cofres.
- **Arte:** fase visual parcial implementada para personaje, NPCs, Guardianes Elementales, retratos, decoración interior y exterior; quedan placeholders en parte de la UI.
- Los cofres exteriores usan un sprite de baúl del atlas `Interiors_free_48x48.png` (región `Rect2(528, 504, 48, 48)`); el placeholder solo permanece para las camas.
- Los árboles exteriores usan el sprite completo de `Serene_Village_48x48.png` (región `Rect2(432, 576, 96, 144)`) sobre las colisiones existentes. Los caminos usan la celda sólida de tierra `(10, 2)` para evitar bordes repetidos.
- En las cinco zonas exteriores se oculta el `ColorRect` placeholder de `DoorTrigger`, sin desactivar sus `Area2D`, colisiones ni etiquetas de interacción. Las decoraciones dispersas mantienen la flor completa centrada `(2,14)` y omiten la celda de seta `(16,23)`, que contenía solo píxeles sueltos.
- Todos los portales exteriores generan en ejecución un sendero de tierra hasta la ruta existente, un umbral de piedra de 2×2 tiles y una entrada flanqueada por vallas con un cartel de madera. Los `ColorRect` heredados de `EnvironmentDetails`, incluidos los claros de enemigos, permanecen ocultos detrás del terreno por capas.
- **Audio:** inexistente.
- **Tests automatizados:** no persistidos en el proyecto; los smoke tests temporales reportaron 267 comprobaciones (sprites/regiones interiores), 235 (orden z), 174 (capas), 107 (texturas interiores), 105 (Fase Visual 2), 82 (Fase Visual 1), 38 (misión/victoria), 26 (Lía/equipo), 61 (quinta zona), 69 (zonas/guardado previo) y 63 (EXP/estadísticas), todos con 0 fallos. El smoke test visual de cofres, árboles y camino añadió 16 comprobaciones sin fallos.
- **Control de versiones:** el directorio no es un repositorio Git.
- **Exportación:** no configurada.
- **Documentación:** `plan_1.md`, `plan_2.md`, `plan3.md`, `plan4.md` y este documento.

Esta estructura está pensada para que cualquier persona o agente pueda localizar rápidamente dónde vive cada sistema, qué archivos están acoplados y qué precauciones tomar antes de modificarlos.
