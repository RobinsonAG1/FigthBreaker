# Recursos de personajes (Ryu / Kaze)

Esta carpeta contiene los assets visuales **extraídos de las láminas que
aportaste** (`gfx/reference/`), no recreaciones. El pipeline elimina el fondo de
los paneles y recorta cada fotograma real; por eso los sprites en partida son
los mismos píxeles de tus imágenes. No se usan servicios externos de imagen.

```
gfx/
├── reference/                  Tus 3 láminas originales (copiadas al proyecto)
├── characters/
│   ├── ryu/
│   │   ├── reference_frames/   Fotogramas recortados de tus láminas ( RGBA )
│   │   ├── portrait.png        Retrato del frame 0 de idle, escalado 2x
│   │   ├── spritesheet.png     Hoja de sprites (55 columnas x 30 filas, celda 160x160)
│   │   ├── manifest.json       Mapa de animaciones -> fila/frame/loop + paleta
│   │   ├── visual_config.tres  FighterVisualConfig ya configurado (SPRITE_SHEET)
│   │   └── *.import            Importación de Godot
│   ├── dyon/                   P1: spritesheet.png, visual_config.tres y portrait.png generados por tools/import_dyon_sheet.py
│   └── kaze/                   spritesheet.png + visual_config.tres generados por tools/import_kaze_sheet.py
│                               (manifest.json de Kaze es del pipeline anterior y ya no se usa)
└── README.md
```

## Personajes

| ID | Nombre | Descripción | Acentos |
|---|---|---|---|
| `ryu` | **RYU** | Luchador de gi blanco, cinturón negro, bandana roja y guantes rojos. Alias: Ryuuro, Kaien. | `#D9242B` / `#8C1017` |
| `kaze` | **KAZE** | Ninja de cabello blanco, bufanda púrpura, traje índigo y vendas violetas. Alias: Kurogane. | `#8F52DB` / `#52298C` |

Paletas completas (en `CharacterPresets` y en cada `manifest.json`):

- **Ryu:** crema `#EDE6D6`, piel `#E3A878`, rojo `#C82E32`, blanco `#F5F3EC`,
  índigo `#3B3A56`, negro `#262634`.
- **Kaze:** blanco `#F5F5FF`, violeta `#8C52D9`, violeta oscuro `#6E40B8`,
  índigo `#2C2A47`, negro `#1A1A2B`, sombra `#101019`.

## Cómo usarlos en Godot

### Opción A: `FighterVisualConfig` (recomendado, sin tocar combate)

El luchador sigue siendo determinista; solo cambia la capa visual:

```gdscript
@onready var fighter: Fighter = $Fighter

func _ready() -> void:
    fighter.visual_config = load("res://gfx/characters/ryu/visual_config.tres")
```

El `Fighter` traduce `(nombre de animación, frame simulado)` a un frame de la
hoja usando `animation_frames` y `frame_lengths`. El frame N de la hoja es
siempre el frame N de la simulación.

### Opción B: `AnimatedSprite2D` / `SpriteFrames`

1. Importa `spritesheet.png` (Godot ya generó el `.import`).
2. Crea un `SpriteFrames` con 55 columnas x 30 filas (o usa `AtlasTexture`
   con `region_size = Vector2(160, 160)`).
3. Para cada entrada de `manifest.json`, crea una animación con:
   - `first_frame = row * columns`
   - `frame_count` frames, en orden
   - `loop` según el manifiesto.

### Opción C: rig articulado (por defecto)

Sin configuración adicional, `Fighter.tscn` usa `FighterRig` con las texturas
procedurales de `FighterRigTextures`, que reproducen los mismos diseños y son
la fuente de la que se generaron las hojas.

## Animaciones (30 filas)

`idle`, `walk_forward`, `walk_back`, `crouch`, `crouch_loop`, `jump_up`,
`jump_forward`, `jump_back`, `jump_land`, `block_high`, `block_low`,
`hitstun_high`, `hitstun_low`, `knockdown`, `win_pose`, `lose_pose`, `intro`,
`light_punch`, `medium_punch`, `heavy_punch`, `light_kick`, `medium_kick`,
`heavy_kick`, `crouch_light_punch`, `crouch_medium_kick`, `crouch_heavy_kick`,
`air_light_punch`, `air_medium_kick`, `air_heavy_kick`, `special_punch`.

Cada ataque tiene exactamente `startup + active + recovery` frames, por lo que
la hoja y la hitbox están sincronizadas.

## Regenerar los assets desde tus láminas

1. Extraer los fotogramas reales (flood-fill del fondo + filtro de componentes):

   ```powershell
   python tools/extract_reference_sprites.py
   ```

2. Montar los spritesheets con el layout que espera el motor:

   ```powershell
   python tools/build_reference_spritesheets.py
   ```

3. Abrir el editor una vez (o `Godot --headless --path . --editor --quit`) para
   reimportar los PNG modificados.

`Arena` asigna automáticamente `visual_config.tres` a cada luchador, así que la
partida usa directamente los sprites de tus láminas. El rig articulado sigue
disponible como alternativa (quita `Fighter.visual_config`).

> Nota: `manifest.json` y `visual_config.tres` no se regeneran con estos
> scripts: solo se rellenan las mismas celdas con el nuevo arte.
