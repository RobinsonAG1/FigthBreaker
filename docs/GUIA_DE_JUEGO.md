# Guía de juego

FightBreaker es un juego de peleas 2D para **dos jugadores en el mismo equipo**
(teclado y/o mandos). Cada partida es al mejor de 3 rondas.

## Cómo empezar

1. Abre `FightBreaker.exe` (ver [COMPILAR.md](COMPILAR.md) para generarlo) o
   ejecuta el proyecto desde el editor de Godot.
2. En el menú principal elige con las flechas (y `Enter`), el ratón o el mando:
   - **Versus Local**: empieza un combate Dyon (jugador 1) contra Kaze (jugador 2).
   - **Controles**: muestra la tabla de teclas. Se cierra con `Esc` o *Cerrar*.
   - **Salir**: cierra el juego.
3. Al terminar el combate aparece la pantalla de resultados.

## Personajes

| | Jugador 1 | Jugador 2 |
|---|---|---|
| Nombre | **Dyon** | **Kaze** |
| Estilo | Luchador callejero | Ninja |
| Aspecto | Chaqueta blanca con capucha, pantalón de chándal negro, faja roja | Pelo blanco, bufanda púrpura, traje índigo |
| Color en el HUD | Rojo | Violeta |

Ambos comparten el mismo repertorio de golpes (misma frame data); cambia el
aspecto y las animaciones.

## Controles

| Acción | Jugador 1 | Jugador 2 |
|---|---|---|
| Moverse | `A` / `D` | `←` / `→` |
| Saltar | `W` | `↑` |
| Agacharse | `S` | `↓` |
| Golpe ligero | `J` | `Num 1` |
| Golpe medio | `K` | `Num 2` |
| Golpe fuerte | `L` | `Num 3` |
| Bloquear | `I` | `Num 0` |
| Start | `Enter` | `Num Enter` |

**Mandos:** el primer mando conectado es el jugador 1 y el segundo el jugador 2.
Cruceta o stick izquierdo para moverse; `X` ligero, `Y` medio, `B` fuerte,
`A` bloquear (distribución Xbox).

Los saltos admiten dirección: arriba + adelante o arriba + atrás.

## Golpes

| Golpe | Cómo | Daño | Se bloquea |
|---|---|---|---|
| Jab | ligero de pie | 40 | alto o bajo |
| Straight | medio de pie | 70 | alto o bajo |
| Hook | fuerte de pie | 110 | alto o bajo |
| Low jab | agachado + ligero | 30 | solo agachado |
| Low kick | agachado + medio | 60 | solo agachado |
| Sweep (derriba) | agachado + fuerte | 90 | solo agachado |
| Air jab | en el aire + ligero | 40 | solo de pie |
| Air kick | en el aire + medio | 70 | solo de pie |
| Air smash | en el aire + fuerte | 100 | solo de pie |
| **Breaker Fist** (especial, derriba) | `↓ ↘ →` + fuerte | 130 | alto o bajo |

- **Especial:** el cuarto de círculo es siempre *hacia el rival*, sea cual sea
  el lado en que estés. Cuesta 50 de la barra de energía (la barra fina bajo la
  vida, máximo 100), que se llena al golpear y al bloquear.
- **Cancelaciones:** un golpe que conecta puede cancelarse en otro más fuerte
  (ligero → medio → fuerte → especial) si pulsas el siguiente a tiempo.

## Defensa

- **Bloquear:** mantén el botón de bloqueo o la dirección contraria al rival.
- **De pie** bloqueas los golpes altos y los ataques aéreos; **agachado**
  bloqueas los golpes bajos. Los golpes "alto o bajo" se bloquean en ambas
  posturas.
- Mientras bloqueas puedes cambiar de postura para cubrir el siguiente golpe.
- Al bloquear recibes un poco de daño en los golpes fuertes (*chip damage*).

## Rondas

- Cada ronda dura **99 segundos** y cada jugador tiene **1000** de vida.
- Gana la ronda quien deja al rival sin vida (K.O.) o quien tiene más vida
  cuando se acaba el tiempo.
- Gana la partida el primero en llevarse **2 rondas** (cuadrados bajo la barra
  de vida).
- El contador de combo aparece al encadenar golpes y se reinicia si el rival
  bloquea o si pasan 1,5 segundos sin conectar.

## Teclas de depuración

| Tecla | Efecto |
|---|---|
| `F1` | Muestra cajas de colisión (azul empuje, verde daño, rojo golpe) y la animación actual |
| `F2` | Pausa |
| `F3` | Avanza un fotograma estando en pausa |
| `F4` | Cámara lenta |

Ninguna de estas teclas cambia el resultado del combate.
