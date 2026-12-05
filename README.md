# FightBreaker

Vertical slice de un juego de pelea 2D determinista hecho con **Godot 4.3+** y **GDScript estáticamente tipado**. Dos jugadores locales, simulación a 60 Hz con matemática entera, máquina de estados por luchador, frame data en recursos, buffer de entradas con detección de cuarto de círculo, cámara dinámica, HUD, luchadores articulados de recorte (cutout) con arte procedural, efectos de impacto y herramientas de depuración (`F1`–`F4`) con cámara lenta y avance fotograma a fotograma.

> Verificado con **Godot 4.7.2 stable** y **GUT 9.6.1** (vendorizado en `addons/gut`). No usa assets externos: el stage, los personajes, los efectos y la UI se generan por código.

---

## Documentación

| Documento | Contenido |
|---|---|
| [docs/GUIA_DE_JUEGO.md](docs/GUIA_DE_JUEGO.md) | Menú, personajes, controles, golpes, defensa y rondas |
| [docs/COMPILAR.md](docs/COMPILAR.md) | Cómo generar `FightBreaker.exe` para Windows |
| [docs/PERSONAJES_Y_SPRITES.md](docs/PERSONAJES_Y_SPRITES.md) | Hojas de sprites, `frame_map` e importación de láminas |
| [gfx/README.md](gfx/README.md) | Estructura de los recursos gráficos |

---

## Ejecutar

- **Jugar:** abre `FightBreaker.exe` (se genera según [docs/COMPILAR.md](docs/COMPILAR.md)).
- **Desde el editor:** abre la carpeta con Godot 4.7.2 y pulsa `F5`. La escena principal es el menú (`res://scenes/ui/main_menu.tscn`); *Versus Local* carga `res://fight_scene.tscn`.

No hace falta configurar el InputMap a mano: `InputConfig.register_all()` registra todas las acciones en tiempo de ejecución (teclado y gamepads con dispositivo explícito).

---

## Controles

| Acción | Jugador 1 | Jugador 2 |
|---|---|---|
| Moverse | `A` / `D` | `←` / `→` |
| Agacharse / saltar | `S` / `W` | `↓` / `↑` |
| Golpe ligero | `J` | `KP 1` |
| Golpe medio | `K` | `KP 2` |
| Golpe fuerte | `L` | `KP 3` |
| Bloquear | `I` | `KP 0` |
| Start | `Enter` | `KP Enter` |
| Debug: cajas + etiquetas | `F1` | `F1` |
| Debug: pausa | `F2` | `F2` |
| Debug: avanzar 1 tick | `F3` | `F3` |
| Debug: cámara lenta 0.35x | `F4` | `F4` |

Gamepads: el jugador 1 usa el dispositivo 0 y el jugador 2 el dispositivo 1 (D-pad o stick izquierdo; `X` ligero, `Y` medio, `B` fuerte, `A` bloquear, `Start`).

### Herramientas de depuración

- `F1` muestra pushboxes (azul), hurtboxes (verde) y hitboxes (rojo), además del nombre de la animación y el frame actual sobre cada luchador.
- `F2` pausa la simulación sin detener el render; `F3` avanza exactamente un tick mientras está pausada.
- `F4` alterna cámara lenta (`Engine.time_scale = 0.35`). Ninguna de estas herramientas modifica el resultado de la simulación.

### Reglas de combate

- **Bloqueo:** botón de bloqueo dedicado; manteniendo atrás también se autobloquea. Agachado bloquea bajos, de pie bloquea altos/overheads. Los golpes `MID` se bloquean en ambas posturas.
- **Especial "Breaker Fist":** cuarto de círculo hacia adelante + fuerte (`↓ ↘ → + Heavy`, con tolerancia de teclado para `↓ → + Heavy`). Cuesta 50 de medidor y se reconoce relativo a la orientación del personaje.
- **Combos:** el contador aparece al encadenar golpes y se reinicia al bloquear o tras 90 ticks sin conectar.
- **Rondas:** al mejor de 3 (2 victorias), 99 segundos por ronda, K.O. o tiempo agotado (se compara vida restante).
- **Hitstop:** al conectar, ambos luchadores se congelan los ticks indicados por el `MoveData`; las entradas siguen almacenándose durante el congelamiento.

---

## Arquitectura

```
project.godot                  Configuración 60 Hz, escena principal, GL Compatibility
scenes/
  Arena.tscn                   Stage + Fighters + Effects + Camera + HUD + Debug
  Fighter.tscn                 Visual/Rig + Visual/Sheet + hurtboxes/hitbox + StateMachine
docs/                          Guía de juego, exportación y pipeline de sprites
scripts/
  ui/
    main_menu.gd               Menú principal: fondo, navegación y tabla de controles
    title_logo.gd              Logo "FIGHTBREAKER" dibujado por código
    menu_fighter.gd            Luchador animado del menú (idle de su hoja de sprites)
    arcade_button.gd           Botón con marco doble y selección neón
    results_screen.gd          Pantalla de resultados
  core/
    constants.gd               Unidades, física, tiempos de ronda, capas
    input_frame.gd             Bits de botones + dirección + metadatos
    input_buffer.gd            Ring buffer acotado, SOCD, expiración, QCF, snapshots
    input_config.gd            Registro runtime de InputMap (teclado, pads, F1-F4)
    input_source.gd            Interfaz de entrada (inyectable)
    local_input_source.gd      Implementación con Input.get_* por jugador
    move_data.gd               Resource: startup/active/recovery, daño, guard, hitstop, animación
    move_database.gd           Frame data de todos los movimientos + clip canónico
  fighter/
    fighter.gd                 Estado autoritativo entero, integración, cajas, guardia, daño,
                               resolución (animación, frame), flash, vibración de hitstop, sombra
    state_machine.gd           Transiciones validadas, una pendiente por tick
    fighter_state.gd           Base de estados (tick, entrada, aterrizaje)
    state_id.gd                IDs y nombres de estado
    states/*.gd                Idle, Walk F/B, Crouch, Jump, Attack, Block, Hitstun,
                               Blockstun, Knockdown
    rig/
      fighter_rig.gd           Jerarquía articulada (pelvis, torso, hombros, codos, caderas,
                               rodillas, tobillos), aplicación de poses, estela y flash
      fighter_rig_textures.gd  Arte procedural por pieza (gi, cabeza, pelo, cinturón, guantes,
                               botas, accesorios distintos por jugador)
      fighter_animations.gd    Tablas de frames por tick: idle, walk, crouch, saltos, ataques,
                               bloqueo, hitstun, knockdown, win/lose/intro
      animation_clip.gd        Modelo de clip (frames, loop, strike_limb, move_id, heavy)
    visual/
      fighter_visual_config.gd Resource que permite cambiar rig -> sprite sheet sin tocar combate
  arena/
    arena.gd                   Reloj de ronda, spawn, hitstop, pushboxes, combate, KO,
                               efectos, pausa/paso/cámara lenta
    stage.gd                   Fondo dibujado por primitivas
    camera_controller.gd       Seguimiento/zoom/clamp/shake (solo vista, usa floats)
    hud.gd                     Vida, medidor, timer, rondas, combos, banner
  effects/
    hit_spark.gd               Chispa de impacto (hit / block / heavy), dibujada por código
    dust_puff.gd               Polvo de paso, salto, aterrizaje y deslizamiento
  debug/
    debug_world.gd             Cajas de colisión + etiquetas de animación/frame
    debug_overlay.gd           Texto de estado/posición/velocidad/facing/frame/animation
tests/                         Suite GUT (10 scripts, 107 tests)
addons/gut/                    GUT 9.6.1 vendorizado
tools/                         Importadores de láminas, sondas y capturas (no forman parte del juego)
export_presets.cfg             Preset de exportación "Windows Desktop"
```

### Separación lógica / vista

- `Fighter.position_units` (`Vector2i`, 1 unidad = 1/100 px) es la **única** fuente de verdad. `Node2D.position` es solo su reflejo en píxeles.
- La simulación decide el frame: `Fighter._resolve_animation_name()` y `_resolve_animation_frame()` traducen estado + `attack_frame` a `(nombre, frame)`. El `FighterRig` solo aplica esa pose; ninguna animación decide timing, hitboxes ni transiciones.
- Las tablas de `FighterAnimations` tienen exactamente `startup + active + recovery` frames por ataque, así que el frame simulado y el frame visual siempre coinciden.
- `CameraController`, `Stage`, `Hud`, `HitSpark`, `DustPuff` y `DebugOverlay` pueden usar `delta` y floats porque **no realimentan** la simulación.
- Las `Area2D` de hurtbox/hitbox existen para estructura, editor y depuración; su `monitoring` está desactivado. El combate se resuelve con AABB enteros en `Arena`.

### Personajes y animación (fase 2.5)

- **Rig articulado de recorte:** `Fighter.tscn` monta `Visual/Rig` (`FighterRig`). Cada pieza visible es un `Sprite2D` hijo de un `Node2D` que rota: pelvis → torso → cuello/cabeza, hombro → codo → muñeca (puño) y cadera → rodilla → tobillo (pie). Las piezas son cabeza, pelo, accesorio, torso, pelvis, brazos, antebrazos, puños, muslos, pantorrillas y pies.
- **Arte procedural reproducible:** `FighterRigTextures.build()` pinta cada pieza pixel a pixel (gi azul con cinturón y banda para P1; brawler rojo con hombreras metálicas, coleta y placa para P2). Sin aleatoriedad, mismo resultado en cada ejecución.
- **Tablas por tick:** `AnimationClip` guarda un `Dictionary` de pose por frame. Incluye idle (10), walk (8), transición de crouch (3) + loop, saltos (41 ticks, variantes up/forward/back), todos los ataques de pie/agachado/aire, especial, bloqueo alto/bajo, hitstun alto/bajo, knockdown (caída, rebote y levantarse), win/lose e intro.
- **Ataques legibles:** anticipación con torso girado, extensión completa en los frames activos y recuperación más lenta. La punta del miembro que golpea (`get_strike_tip_units()`) cae dentro de la hitbox del movimiento y sobresale de la pushbox en ambos sentidos.
- **Efectos:** chispas de impacto (hit/block/heavy) en el punto de contacto, flash blanco del defensor, vibración de 1–2 px durante el hitstop, shake de cámara para fuertes/knockdown, estela del miembro en golpes pesados, polvo de paso/salto/aterrizaje/deslizamiento, sombra elíptica que se encoge con la altura del salto y squash-and-stretch al saltar y aterrizar.
- **Intercambio por sprite sheet:** `FighterVisualConfig` (`scripts/fighter/visual/fighter_visual_config.gd`) selecciona `RIGGED` o `SPRITE_SHEET`, con textura, `hframes`/`vframes`, frame inicial por animación y longitud de loop. Cambiar de rig a hoja no toca ninguna línea de combate; el test `test_sprite_sheet_mode_swaps_the_visual_layer_only` lo demuestra.

### Personajes Dyon / Kaze

- **Dyon (P1), luchador callejero:** chaqueta blanca con capucha, camiseta y pantalón de chándal negros, faja roja, guantes sin dedos, aura de rayos azules y golpes de fuego. Acento de HUD: rojo. Usa la hoja de sprites de `gfx/characters/dyon/` (generada con `python tools/import_dyon_sheet.py` desde `gfx/reference/dyon_sheet_source.png`, que también crea el retrato del menú).
- **Ryuro** (luchador de forja, chaleco carbón y naranja brasa) queda como diseño del rig articulado procedural: es lo que se ve si P1 no tiene `visual_config`.
- **Kaze (P2):** pelo blanco erizado, bufanda púrpura con cola larga, traje ninja índigo, vendas violetas y botas tabi oscuras. Usa la hoja de sprites de `gfx/characters/kaze/`.
- `scripts/fighter/visual/character_presets.gd` centraliza nombres, paletas, colores de HUD y rutas de assets. Un `visual_config_path` vacío hace que `Arena` use el rig articulado para ese personaje; `fighter_rig_textures.gd` fija los trajes por personaje.
- `gfx/characters/ryuro/portrait.png` (ya no se usa en el menú) se genera desde el rig con `tools/capture_portrait.gd` (requiere renderizador, sin `--headless`).
- `stages/training_stage/stage.gd` dibuja el escenario: templo pagoda nocturno, luna grande, cerezos en flor, linternas y tarima de madera. Es 100 % procedural y determinista.
- **Hoja de Kaze:** `tools/import_kaze_sheet.py` recorta `gfx/reference/kaze_sheet_source.png` (fondo transparente), escala y alinea cada fotograma por los pies y genera `gfx/characters/kaze/spritesheet.png` y `visual_config.tres`. El campo `frame_map` del config indica el fotograma de la hoja para cada tick de cada animación. Para regenerarla: `python tools/import_kaze_sheet.py` (con `--preview` dibuja una lámina de control).
- `gfx/reference/` guarda las láminas originales. `tools/extract_reference_sprites.py` y `tools/build_reference_spritesheets.py` generan las hojas de sprites. La carpeta `gfx/characters/ryu/` es del diseño anterior y ya no se usa en el juego.

### Determinismo

- Simulación fija a 60 Hz, sin acumulación de `delta`, sin `randf()`, sin `move_and_slide()`, `RigidBody2D` ni fuerzas del motor.
- Orden de tick fijo en `Arena`: entradas → hitstop → `p1.simulate()` → `p2.simulate()` → pushboxes → golpes → combos → timer/KO.
- El buffer de entradas es un ring buffer de tamaño acotado (6 por defecto, configurable 5–8) y entra en el snapshot de estado.
- Las transiciones se validan contra una tabla y se aplican **al final del tick**; una segunda petición en el mismo tick se rechaza con `push_error`.

---

## Tests

La suite usa GUT y cubre determinismo, máquina de estados (válidas, inválidas y dobles), movimiento y arco de salto exactos, límites del escenario, orientación/cross-up, expiración y SOCD del buffer, QCF con orientación invertida, combate/guardia/knockdown, rondas y casos límite (todos los botones, misma X, esquina, sin gamepad).

Los tests de animación (`tests/test_animation.gd`) verifican además que:

- existe cada animación obligatoria y ninguna está vacía;
- la longitud de cada clip de ataque es exactamente `startup + active + recovery`;
- la pose activa difiere de la de anticipación y de idle;
- la punta del miembro está dentro de la hitbox en el primer frame activo, con ambos `facing`;
- el miembro sobresale de la pushbox;
- el rig contiene todas las piezas/joints (con `push_error` si falta algo) y P1/P2 tienen siluetas distintas;
- la pose se resetea limpiamente entre animaciones;
- el frame simulado mapea 1:1 al frame de animación;
- cambiar a sprite sheet no altera el combate.

Desde la línea de comandos (headless):

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . `
  -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
```

Resultado actual:

```
Scripts          10
Tests           107
Passing         107
Asserts        3023
---- All tests passed! ----
```

También se pueden ejecutar desde el editor con el panel de GUT.

---

## Notas de diseño y trade-offs

- **Raíz `Node2D`, no `CharacterBody2D`:** al no usar física del motor, `CharacterBody2D` solo aportaría confusión. El movimiento y la gravedad se integran a mano en enteros.
- **AABB propios en vez de `Area2D`:** garantiza resultados reproducibles y facilita tests sin árbol de escena físico. Las `Area2D` se mantienen como espejo visual/estructural.
- **Bloqueo dedicado además de "atrás":** evita ambigüedad entre caminar atrás y bloquear, y permite bloquear de pie sin retroceder.
- **Arte procedural en vez de assets:** el proyecto es autocontenido. Las piezas del rig se generan por código y `FighterVisualConfig` permite sustituirlas por un sprite sheet real sin tocar la lógica.
- **Animación dirigida por la simulación:** las tablas tienen un pose por tick en lugar de curvas interpoladas. Es más rígido visualmente, pero garantiza que el frame dibujado sea siempre el frame de colisión, incluso en cámara lenta o paso a paso.
- **Un solo `Arena` llama a `simulate()`:** el orden no depende del orden de proceso del árbol.
- **Sin rollback/netcode:** el vertical slice es local; la simulación determinista deja la puerta abierta a añadirlo después.

### Añadir un movimiento

1. Crear el `MoveData` en `scripts/core/move_database.gd` (startup, active, recovery, daño, knockback, hitstun, blockstun, hitstop, guardia, hitbox).
2. Asignarle un `animation` canónico y mapearlo en `MoveDatabase.get_move()` según postura/botón.
3. Añadir el clip en `FighterAnimations` si no existe (los ataques se generan con `_build_attack` a partir del `MoveData`).
4. Ajustar la hitbox si hace falta: el test de alineación exige que la punta del miembro caiga dentro de ella en el primer frame activo.

La lógica de golpe, hitstop, guardia y efectos se reutiliza sin cambios.
