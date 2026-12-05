# Generar el ejecutable (.exe)

El juego se exporta a un único `FightBreaker.exe` para Windows (64 bits) con
los datos del juego incrustados. No necesita instalación: se copia y se
ejecuta.

## Requisitos

- **Godot 4.7.2 stable** (el mismo con el que se edita el proyecto).
- **Plantillas de exportación de Godot 4.7.2** (unos 1,3 GB, se instalan una
  sola vez por versión de Godot):
  - Desde el editor: *Editor → Gestionar plantillas de exportación →
    Descargar e instalar*.
  - O a mano: descarga `Godot_v4.7.2-stable_export_templates.tpz` de la
    página de versiones de Godot e instálalo con *Instalar desde archivo*.
    Las plantillas quedan en `%APPDATA%\Godot\export_templates\4.7.2.stable\`.

## Exportar desde el editor

1. Abre el proyecto en Godot.
2. *Proyecto → Exportar…* y elige el preset **Windows Desktop** (ya está
   configurado en `export_presets.cfg`).
3. Pulsa *Exportar proyecto*, desmarca *Exportar con depuración* para la
   versión final y guarda en `build/windows/FightBreaker.exe`.

## Exportar desde la línea de comandos

Desde la carpeta del proyecto:

```powershell
New-Item -ItemType Directory -Force build\windows
& "C:\ruta\a\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" build/windows/FightBreaker.exe
```

## Qué incluye el preset

| Opción | Valor |
|---|---|
| Arquitectura | x86_64 |
| Datos | incrustados en el `.exe` (`binary_format/embed_pck`) |
| Renderizador | Compatibilidad (OpenGL 3.3), funciona en gráficas modestas |
| Excluido | `tests/`, `tools/`, `addons/gut/`, `gfx/reference/`, `gfx/characters/ryu/`, los `reference_frames/` y los `manifest.json` (no se usan al jugar) |
| Tamaño | unos 107 MB |

La carpeta `build/` está en `.gitignore`: el ejecutable no se sube al
repositorio. Para compartirlo, adjúntalo a una *Release* de GitHub o pásalo
directamente.

## Problemas frecuentes

- **"No export template found"**: faltan las plantillas o no coinciden con la
  versión del editor (deben ser exactamente 4.7.2.stable).
- **Windows SmartScreen avisa al abrirlo**: el ejecutable no está firmado.
  Pulsa *Más información → Ejecutar de todas formas*.
- **El icono es el de Godot**: para cambiarlo, asigna un `.ico` en
  `application/icon` del preset y configura `rcedit` en *Configuración del
  editor → Exportar → Windows*.
