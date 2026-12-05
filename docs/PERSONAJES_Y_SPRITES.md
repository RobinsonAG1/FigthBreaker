# Personajes y hojas de sprites

Cómo se dibujan los luchadores y cómo cambiar o añadir arte sin tocar el
combate.

## Idea general

La simulación decide en cada tick (60 por segundo) qué **animación** y qué
**fotograma** toca: `Fighter._resolve_animation_name()` y
`_resolve_animation_frame()`. La capa visual solo lo muestra. Hay dos formas
de mostrarlo, elegidas por un `FighterVisualConfig`:

| Modo | Qué se ve | Quién lo usa |
|---|---|---|
| `RIGGED` | Muñeco articulado con piezas pintadas por código (`scripts/fighter/rig/`) | Ryuro (diseño de reserva) |
| `SPRITE_SHEET` | Fotogramas de una hoja de sprites | Dyon (P1) y Kaze (P2) |

Qué configuración usa cada jugador se define en
`scripts/fighter/visual/character_presets.gd` (`visual_config_path`). Si está
vacío, se usa el rig.

## FighterVisualConfig

Recurso `.tres` en `gfx/characters/<personaje>/visual_config.tres`:

| Campo | Significado |
|---|---|
| `mode` | `1` = `SPRITE_SHEET` |
| `sprite_sheet` | La textura `spritesheet.png` |
| `hframes` / `vframes` | Columnas y filas de la hoja (todas las celdas miden lo mismo) |
| `frame_map` | Para cada animación, un `PackedInt32Array` con **el índice de celda que se muestra en cada tick** |
| `sheet_offset` | Desplazamiento para que los pies queden en el suelo |

Reglas de `frame_map`:

- Animaciones en bucle (`idle`, `walk_*`, `block_*`, `hitstun_*`, `crouch_loop`,
  `intro`, `win_pose`, `lose_pose`) se repiten con su propia longitud.
- El resto se "congela" en su último valor si la acción dura más.
- En los ataques, la longitud es `startup + active + recovery` del golpe
  (`scripts/core/move_database.gd`) y los ticks activos muestran la pose más
  extendida, para que lo que se ve coincida con la caja de golpe.

## Animaciones que pide el motor

`idle`, `walk_forward`, `walk_back`, `crouch`, `crouch_loop`, `jump_up`,
`jump_forward`, `jump_back`, `jump_land`, `block_high`, `block_low`,
`hitstun_high`, `hitstun_low`, `knockdown`, `win_pose`, `lose_pose`, `intro`,
`light_punch`, `medium_punch`, `heavy_punch`, `crouch_light_punch`,
`crouch_medium_kick`, `crouch_heavy_kick`, `air_light_punch`,
`air_medium_kick`, `air_heavy_kick`, `special_punch`
(además `light_kick`, `medium_kick`, `heavy_kick`, que hoy no usa ningún golpe).

## Importar una lámina dibujada a mano

Los scripts de `tools/` convierten una lámina libre (figuras sueltas sobre
fondo transparente) en la hoja y el `.tres` que usa el juego:

| Personaje | Lámina original | Script |
|---|---|---|
| Dyon | `gfx/reference/dyon_sheet_source.png` | `tools/import_dyon_sheet.py` |
| Kaze | `gfx/reference/kaze_sheet_source.png` | `tools/import_kaze_sheet.py` |

Requisitos: Python 3 con `pillow`, `numpy` y `scipy`.

```powershell
python tools/import_dyon_sheet.py --preview vista_previa.png
```

Qué hace:

1. Limpia la transparencia: lo casi invisible desaparece y el resto queda
   opaco, con bordes nítidos de pixel art.
2. Separa cada figura y le da un nombre `fila.columna` según su posición en la
   lámina (por ejemplo `4.10` = fila 4, figura 10).
3. Escala todas las figuras con el mismo factor para que el reposo mida 146 px
   y las alinea por los pies.
4. Empaqueta en `gfx/characters/<personaje>/spritesheet.png` solo las figuras
   usadas y escribe `visual_config.tres`. El de Dyon también genera
   `portrait.png`.

Con `--preview` dibuja todas las figuras numeradas; las marcadas con `*` son
las que se usan. Es la referencia para editar las tablas.

### Cambiar qué fotogramas usa una animación

Al principio de cada script están las tablas:

- `ATTACKS`: secuencia de figuras de cada golpe y la figura "pico" (la que se ve
  en los ticks activos).
- `LOOPS`: animaciones en bucle; `hold(("1.1", 6), ...)` = mostrar `1.1`
  durante 6 ticks.
- `FIXED`: animaciones de una sola pasada (salto, derribo…) con la duración
  exacta del clip (salto 41 ticks, derribo 55).

Tras editar, vuelve a ejecutar el script y abre Godot para que reimporte la
hoja.

### Consejos para dibujar láminas nuevas

- Fondo **transparente**, sin resplandores semitransparentes alrededor de la
  figura (se recortarían con borde duro).
- Las figuras no deben tocarse entre sí; los efectos que salgan de una figura
  sí pueden tocarla (se quedan con ella).
- Mismo tamaño de personaje en todas las figuras y mirando a la **derecha**.
- Poses útiles que hoy faltan: bloqueo de pie y agachado, salto en el aire,
  golpes agachado y golpes aéreos propios.

## Menú principal

`scripts/ui/menu_fighter.gd` reproduce la animación `idle` del `frame_map` de
cada personaje en el menú, así que al regenerar una hoja el menú se actualiza
solo.
