# Last Land

Juego 3D de navegación y supervivencia desarrollado con Godot 4.6 y GDScript.

## Ejecutar el proyecto

1. Abre Godot 4.6 Standard.
2. Importa `project.godot`.
3. Espera a que termine la importación de modelos y audio.
4. Presiona `F5` para iniciar desde el menú principal.

Desde PowerShell también puede ejecutarse con:

```powershell
Godot_v4.6-stable_win64.exe --path C:\ruta\a\last_land
```

## Controles

- `A`, `D` o flechas izquierda/derecha: dirigir el barco.
- `Espacio`: activar el objeto almacenado.
- `Esc`: pausar o reanudar.
- También se admite control mediante joystick.

## Campaña

1. Aguas abiertas: 100 m.
2. Islas perdidas: 200 m.
3. Tormenta final: 300 m.

La dificultad, velocidad y densidad de obstáculos aumentan en cada nivel. El progreso, los niveles desbloqueados y los récords se guardan automáticamente.

## Organización

- `autoload/`: estado global, audio, guardado, configuración y flujo de niveles.
- `scripts/player/`: movimiento, estados y colisiones del barco.
- `scripts/components/`: generación de obstáculos.
- `scripts/items/`: objetos coleccionables y generación.
- `scripts/core/`: HUD, puntuación, rendimiento y control de nivel.
- `scenes/levels/`: niveles de la campaña.
- `audio/`: música y ambientes.

## Audio

Las pistas MP3 de menú y niveles se reproducen en bucle. Los efectos cortos usan audio procedural mientras no existan archivos específicos. Los volúmenes de música y efectos pueden ajustarse desde Opciones.
