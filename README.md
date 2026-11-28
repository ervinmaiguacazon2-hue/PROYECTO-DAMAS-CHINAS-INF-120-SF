# Juego de Damas Chinas en Lazarus Pascal

Juego de damas para dos jugadores en el mismo computador, hecho con Lazarus y programación orientada a objetos. Las reglas están en una clase (`TDamas`) y el formulario solo dibuja el tablero y recibe los clics.

## Características

- Tablero de 8x8 con fichas normales y reinas.
- Movimientos y capturas validados.
- Captura múltiple (la misma ficha sigue capturando).
- Regla de soplar: si un jugador podía capturar y no lo hizo, su rival puede quitarle esa ficha.
- Aviso de ganador, marcador de partidas ganadas y reinicio.
- Ayuda visual: puntos verdes en las casillas a las que puede ir la ficha seleccionada.

## Cómo ejecutarlo

1. Instala [Lazarus](https://www.lazarus-ide.org/) (incluye el compilador Free Pascal).
2. Abre el archivo `.lpi` del proyecto en Lazarus.
3. Presiona **F9** para compilar y ejecutar.

## Cómo se juega

1. El jugador 1 (fichas blancas) empieza. El turno actual se muestra en pantalla.
2. Haz clic en una de tus fichas: se marca con un borde amarillo y aparecen puntos verdes con los movimientos posibles.
3. Haz clic en la casilla de destino para mover.
4. Si tu ficha puede seguir capturando, queda seleccionada y debes continuar con ella.
5. Si un rival omitió una captura, su ficha aparece con un **aro rojo**: haz clic sobre ella para soplarla.
6. Gana quien deja al rival sin fichas o sin jugadas posibles.

Las fichas normales avanzan y capturan solo hacia adelante. Las reinas (círculo amarillo en el centro) se mueven en diagonal todas las casillas que quieran.

## Estructura del proyecto

| Archivo | Qué contiene |
|---|---|
| `udamas.pas` | Clase `TDamas`: tablero, turnos, movimientos, capturas, soplo y fin de partida. No usa componentes visuales. |
| `uventada.pas` / `uventada.lfm` | Formulario `Form1`: StringGrid como tablero, etiquetas de turno y marcador, botones. |

### Valores del tablero

| Valor | Significado |
|---|---|
| 0 | Casilla vacía |
| 1 / 2 | Ficha normal del jugador 1 / 2 |
| 3 / 4 | Reina del jugador 1 / 2 |

## Autores

- Ervin Maigua Cazon_225037076

Universidad Autónoma "Gabriel René Moreno" - FICCT, Santa Cruz, Bolivia.