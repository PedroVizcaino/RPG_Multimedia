# RPG_Multimedia

RPG 2D creado con **Godot 4.7.2** y **GDScript 2.0**. El proyecto incluye cinco zonas exteriores conectadas, ocho interiores, diálogos, combates por turnos, equipo, misiones y guardado.

## Requisitos

- **Godot 4.7.2 Standard** (no hace falta la versión .NET).
- **Git**, para clonar y actualizar el proyecto.
- Windows, macOS o Linux.

No se necesitan plugins ni dependencias externas para abrir y ejecutar el juego.

## Instalar Godot

1. Descarga Godot **4.7.2 Standard** desde la [página oficial de descargas](https://godotengine.org/download/archive/4.7.2-stable/). Elige la versión correspondiente a tu sistema operativo; no descargues la edición .NET.
2. Instala o descomprime el ejecutable en una ubicación conveniente. En algunas plataformas, Godot se distribuye como una aplicación portátil y no requiere instalación.
3. Abre Godot. Las plantillas de exportación solo son necesarias si más adelante quieres generar una versión distribuible del juego.

## Descargar el repositorio

Abre una terminal, ve a la carpeta donde quieras guardar el proyecto y clónalo:

```bash
git clone https://github.com/PedroVizcaino/RPG_Multimedia.git
cd RPG_Multimedia
```

La URL HTTPS sirve para descargar el repositorio público. Para subir cambios necesitarás autenticarte con GitHub; puedes configurar SSH o un gestor de credenciales de Git. **No guardes ni compartas tokens o claves privadas en el proyecto.**

## Abrir y ejecutar el juego

1. En Godot, elige **Importar** o **Importar proyecto existente**.
2. Selecciona el archivo `project.godot` dentro de la carpeta `RPG_Multimedia`.
3. Espera a que termine el escaneo inicial y la importación de recursos.
4. Pulsa **Ejecutar proyecto** (F5 o el botón de reproducir) para iniciar desde la escena principal. Está configurada como `scenes/title_screen.tscn`. F6 ejecuta solo la escena abierta.

También puedes abrir el proyecto desde una terminal si el ejecutable de Godot está disponible en el `PATH`:

```bash
godot --path . --editor
```

Para iniciar directamente el juego:

```bash
godot --path .
```

Si tu sistema llama al ejecutable `godot4`, sustituye `godot` por `godot4`.

## Controles

| Acción | Tecla |
|---|---|
| Moverse | W, A, S, D |
| Interactuar, hablar, entrar o activar un objeto | Enter |
| Abrir o cerrar pausa | Escape |

## Empezar a trabajar

1. Antes de cambiar el código, revisa [estado actual del juego.md](estado%20actual%20del%20juego.md), que describe la arquitectura, los autoloads, escenas, zonas y sistemas actuales.
2. Abre `project.godot` en Godot y usa el editor para modificar escenas y recursos.
3. La lógica está en `scripts/`, las escenas en `scenes/`, los datos de combate y objetos en `resources/`, y los gráficos en `assets/`.
4. `GameState` y `SceneManager` son autoloads configurados en `project.godot`; coordinan el estado de la partida y las transiciones entre escenas.
5. Ejecuta el proyecto con F5 y prueba el recorrido o sistema que hayas modificado. Para ejecutar solo la escena abierta, usa F6. Para comprobar que el proyecto carga sin abrir una ventana:

   ```bash
   godot --headless --path . --editor --quit
   ```

6. Guarda los cambios en Git. Un flujo sencillo para trabajar en una rama es:

   ```bash
   git pull
   git switch -c mi-cambio
   # Edita y prueba el proyecto
   git add .
   git commit -m "Describe el cambio"
   git push -u origin mi-cambio
   ```

   Después puedes abrir un *pull request* en GitHub para integrar la rama en `main`. Si trabajas directamente en `main`, sincroniza antes de empezar y revisa `git status` antes de confirmar cambios.

## Notas sobre archivos del proyecto

- `.godot/` contiene datos locales generados por el editor; está excluido de Git y se puede regenerar.
- Godot crea archivos `.import` y `.uid` como metadatos de recursos y scripts. Déjalos bajo control de versiones cuando Godot los genere; no los edites manualmente.
- No subas archivos de guardado personales, credenciales ni claves privadas.
