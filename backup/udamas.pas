unit udamas;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;
type
  TTablero=array[0..7, 0..7]of Integer;
  TMarcas=array[0..7, 0..7]of Boolean;

  { TDamas }
  TDamas = class
  private
    FTablero:TTablero;
    FTurno:Integer; // 1 = Jugador 1, 2 = Jugador 2
    FCadF,FCadC:Integer; // ficha que debe seguir capturando (-1 = ninguna)
    FSoplo:TMarcas;       // fichas rivales que omitieron capturar (se pueden soplar)
    FHaySoplo:Boolean;
    function EnRango(f,c:Integer):Boolean;
    function Validar(fi,ci,fd,cd:Integer;out fc,cc:Integer):Boolean;
    procedure Coronar(f,c:Integer);
    function PuedeCapturar(f,c:Integer):Boolean;
    function TieneMovimientos:Boolean;
    function Omitidas(out m:TMarcas):Boolean;
    procedure LimpiarSoplo;
  public
    constructor Create;
    procedure Inicializar;
    procedure CambiarTurno;
    function EsPropia(ficha:Integer):Boolean;
    function EsRival(ficha:Integer):Boolean;
    // Procesos separados del juego
    function MovimientoNormal(fi,ci,fd,cd:Integer):Boolean;
    function MovimientoReina(fi, ci, fd, cd: Integer):Boolean;
    function Capturar(fi,ci,fd,cd:Integer;out fc,cc:Integer):Boolean;
    function Mover(fi,ci,fd,cd: Integer): Boolean;
    // Consulta del estado actual
    function MovimientoValido(fi, ci, fd, cd: Integer): Boolean;
    function Casilla(fila, col: Integer): Integer;
    function TurnoActual: Integer;
    function EnCadena: Boolean;
    function CadFila: Integer;
    function CadCol: Integer;
    function Ganador: Integer; // 0 = sigue la partida, 1 o 2 = ganador
    // Soplar: penalizar al rival que omitió una captura
    procedure OmitirTurno;
    function HaySoplo: Boolean;
    function PuedeSoplar(f, c: Integer): Boolean;
    function Soplar(f, c: Integer): Boolean;
  end;

implementation

{ TDamas }

function TDamas.EnRango(f, c: Integer): Boolean;
begin
  Result := (f >= 0) and (f <= 7) and (c >= 0) and (c <= 7);
end;

function TDamas.EsPropia(ficha: Integer): Boolean;
begin
  if FTurno = 1 then
    Result := (ficha = 1) or (ficha = 3)
  else
    Result := (ficha = 2) or (ficha = 4);
end;

function TDamas.EsRival(ficha: Integer): Boolean;
begin
  if FTurno = 1 then
    Result := (ficha = 2) or (ficha = 4)
  else
    Result := (ficha = 1) or (ficha = 3);
end;

procedure TDamas.CambiarTurno;
begin
  if FTurno = 1 then
    FTurno := 2
  else
    FTurno := 1;
  FCadF := -1;
  FCadC := -1;
  LimpiarSoplo;
end;

procedure TDamas.Coronar(f, c: Integer);
begin
  if (FTablero[f, c] = 1) and (f = 0) then
    FTablero[f, c] := 3; // Reina Jugador 1
  if (FTablero[f, c] = 2) and (f = 7) then
    FTablero[f, c] := 4; // Reina Jugador 2
end;

constructor TDamas.Create;
begin
  Inicializar;
end;

procedure TDamas.Inicializar;
var
  f, c: Integer;
begin
  // limpiar tablero
  for f := 0 to 7 do
    for c := 0 to 7 do
      FTablero[f, c] := 0;
  // fichas j2
  for f := 0 to 2 do
    for c := 0 to 7 do
      if (f + c) mod 2 <> 0 then
        FTablero[f, c] := 2;
  // fichas j1
  for f := 5 to 7 do
    for c := 0 to 7 do
      if (f + c) mod 2 <> 0 then
        FTablero[f, c] := 1;
  FTurno := 1;
  FCadF := -1;
  FCadC := -1;
  LimpiarSoplo;
end;

function TDamas.MovimientoNormal(fi, ci, fd, cd: Integer): Boolean;
var
  ficha: Integer;
begin
  Result := False;
  ficha := FTablero[fi, ci];
  // Solo fichas normales (1 o 2) y destino vacío
  if not ((ficha = 1) or (ficha = 2)) then Exit;
  if FTablero[fd, cd] <> 0 then Exit;

  // Desplazamiento diagonal de 1 casilla hacia adelante
  if (Abs(fd - fi) = 1) and (Abs(cd - ci) = 1) then
    Result := ((ficha = 1) and (fd < fi)) or  // Sube
              ((ficha = 2) and (fd > fi));    // Baja
end;

function TDamas.MovimientoReina(fi, ci, fd, cd: Integer): Boolean;
var
  ficha, df, dc, sf, sc, f, c: Integer;
begin
  Result := False;
  ficha := FTablero[fi, ci];
  // Solo reinas (3 o 4) y destino vacío
  if not ((ficha = 3) or (ficha = 4)) then Exit;
  if FTablero[fd, cd] <> 0 then Exit;

  df := fd - fi;
  dc := cd - ci;
  // Debe ser una diagonal
  if (df = 0) or (Abs(df) <> Abs(dc)) then Exit;

  // Sentido de avance en cada eje (+1 o -1)
  if df > 0 then sf := 1 else sf := -1;
  if dc > 0 then sc := 1 else sc := -1;

  // El camino hasta el destino debe estar libre
  f := fi + sf;
  c := ci + sc;
  while f <> fd do
  begin
    if FTablero[f, c] <> 0 then Exit;
    Inc(f, sf);
    Inc(c, sc);
  end;
  Result := True;
end;

function TDamas.Capturar(fi, ci, fd, cd: Integer; out fc, cc: Integer): Boolean;
var
  ficha, df, dc, sf, sc, f, c, hf, hc: Integer;
begin
  Result := False;
  fc := -1;
  cc := -1;

  ficha := FTablero[fi, ci];
  if ficha = 0 then Exit;
  if FTablero[fd, cd] <> 0 then Exit;

  df := fd - fi;
  dc := cd - ci;
  if (df = 0) or (Abs(df) <> Abs(dc)) then Exit;

  // Ficha normal: salto de exactamente 2 casillas, solo hacia adelante
  if (ficha = 1) or (ficha = 2) then
  begin
    if Abs(df) <> 2 then Exit;
    // Solo captura hacia adelante: j1 sube (fila baja), j2 baja (fila sube)
    if (ficha = 1) and (df > 0) then Exit;
    if (ficha = 2) and (df < 0) then Exit;
    hf := (fi + fd) div 2;
    hc := (ci + cd) div 2;
    if EsRival(FTablero[hf, hc]) then
    begin
      fc := hf;
      cc := hc;
      Result := True;
    end;
    Exit;
  end;

  // Reina: en la diagonal debe haber exactamente una ficha rival
  // (las demás casillas libres) y se puede caer en cualquier casilla vacía después
  if df > 0 then sf := 1 else sf := -1;
  if dc > 0 then sc := 1 else sc := -1;

  hf := -1;
  hc := -1;
  f := fi + sf;
  c := ci + sc;
  while f <> fd do
  begin
    if FTablero[f, c] <> 0 then
    begin
      // ficha propia o segunda ficha en el camino: no se puede saltar
      if (hf <> -1) or (not EsRival(FTablero[f, c])) then Exit;
      hf := f;
      hc := c;
    end;
    Inc(f, sf);
    Inc(c, sc);
  end;

  if hf <> -1 then
  begin
    fc := hf;
    cc := hc;
    Result := True;
  end;
end;

// Valida un movimiento (simple o captura) sin ejecutarlo
function TDamas.Validar(fi, ci, fd, cd: Integer; out fc, cc: Integer): Boolean;
begin
  Result := False;
  fc := -1;
  cc := -1;
  if not (EnRango(fi, ci) and EnRango(fd, cd)) then Exit;
  if not EsPropia(FTablero[fi, ci]) then Exit;

  // En medio de una captura multiple: solo la misma ficha y solo capturando
  if EnCadena then
  begin
    if (fi <> FCadF) or (ci <> FCadC) then Exit;
    Result := Capturar(fi, ci, fd, cd, fc, cc);
    Exit;
  end;

  if MovimientoNormal(fi, ci, fd, cd) or MovimientoReina(fi, ci, fd, cd) then
    Result := True
  else
    Result := Capturar(fi, ci, fd, cd, fc, cc);
end;

function TDamas.MovimientoValido(fi, ci, fd, cd: Integer): Boolean;
var
  fc, cc: Integer;
begin
  Result := Validar(fi, ci, fd, cd, fc, cc);
end;

function TDamas.Mover(fi, ci, fd, cd: Integer): Boolean;
var
  ficha, fc, cc: Integer;
  om: TMarcas;
  hayOm: Boolean;
begin
  Result := False;
  if not Validar(fi, ci, fd, cd, fc, cc) then Exit;

  // Fichas del jugador que podían capturar antes de mover (para soplar)
  hayOm := Omitidas(om);

  ficha := FTablero[fi, ci];
  FTablero[fd, cd] := ficha;
  FTablero[fi, ci] := 0;
  if fc >= 0 then
    FTablero[fc, cc] := 0; // Elimina la ficha capturada
  Coronar(fd, cd);

  if (fc >= 0) and PuedeCapturar(fd, cd) then
  begin
    // Hubo captura y la misma ficha puede seguir: no se cambia el turno
    FCadF := fd;
    FCadC := cd;
    LimpiarSoplo;
  end
  else
  begin
    CambiarTurno; // limpia el soplo anterior
    if (fc < 0) and hayOm then
    begin
      // Movió sin capturar pudiendo hacerlo: esas fichas se pueden soplar
      om[fd, cd] := om[fi, ci]; // si la ficha que movió podía capturar, se sigue su rastro
      om[fi, ci] := False;
      FSoplo := om;
      FHaySoplo := True;
    end;
  end;

  Result := True;
end;

// Indica si la ficha en (f,c) tiene alguna captura disponible
function TDamas.PuedeCapturar(f, c: Integer): Boolean;
var
  i, j, x, y: Integer;
begin
  Result := False;
  for i := 0 to 7 do
    for j := 0 to 7 do
      if Capturar(f, c, i, j, x, y) then
      begin
        Result := True;
        Exit;
      end;
end;

// Indica si el jugador del turno actual tiene al menos un movimiento legal
function TDamas.TieneMovimientos: Boolean;
var
  fi, ci, fd, cd, fc, cc: Integer;
begin
  Result := False;
  for fi := 0 to 7 do
    for ci := 0 to 7 do
      if EsPropia(FTablero[fi, ci]) then
        for fd := 0 to 7 do
          for cd := 0 to 7 do
            if Validar(fi, ci, fd, cd, fc, cc) then
            begin
              Result := True;
              Exit;
            end;
end;

// Pierde quien, en su turno, no tiene fichas o no puede mover
function TDamas.Ganador: Integer;
var
  f, c, n: Integer;
begin
  if not TieneMovimientos then
  begin
    if FTurno = 1 then
      Result := 2
    else
      Result := 1;
    Exit;
  end;

  // Si el rival se quedó sin fichas (por ejemplo, tras soplar), gana el del turno
  n := 0;
  for f := 0 to 7 do
    for c := 0 to 7 do
      if EsRival(FTablero[f, c]) then Inc(n);
  if n = 0 then
    Result := FTurno
  else
    Result := 0;
end;

// Marca las fichas del turno actual que tienen captura disponible.
// Si hay una cadena en curso, solo cuenta la ficha de la cadena.
function TDamas.Omitidas(out m: TMarcas): Boolean;
var
  f, c: Integer;
begin
  Result := False;
  for f := 0 to 7 do
    for c := 0 to 7 do
    begin
      m[f, c] := False;
      if EsPropia(FTablero[f, c]) and
         ((not EnCadena) or ((f = FCadF) and (c = FCadC))) and
         PuedeCapturar(f, c) then
      begin
        m[f, c] := True;
        Result := True;
      end;
    end;
end;

procedure TDamas.LimpiarSoplo;
begin
  FHaySoplo := False;
  FillChar(FSoplo, SizeOf(FSoplo), 0);
end;

// El jugador pasa el turno: si le quedaban capturas por hacer, se podrá soplar
procedure TDamas.OmitirTurno;
var
  om: TMarcas;
  hay: Boolean;
begin
  hay := Omitidas(om);
  CambiarTurno; // limpia cadena y soplo anterior
  if hay then
  begin
    FSoplo := om;
    FHaySoplo := True;
  end;
end;

function TDamas.HaySoplo: Boolean;
begin
  Result := FHaySoplo;
end;

function TDamas.PuedeSoplar(f, c: Integer): Boolean;
begin
  Result := FHaySoplo and EnRango(f, c) and FSoplo[f, c];
end;

// Quita del tablero la ficha que omitió capturar. No cambia el turno.
function TDamas.Soplar(f, c: Integer): Boolean;
begin
  Result := PuedeSoplar(f, c);
  if Result then
  begin
    FTablero[f, c] := 0;
    LimpiarSoplo;
  end;
end;

function TDamas.EnCadena: Boolean;
begin
  Result := FCadF >= 0;
end;

function TDamas.CadFila: Integer;
begin
  Result := FCadF;
end;

function TDamas.CadCol: Integer;
begin
  Result := FCadC;
end;

function TDamas.Casilla(fila, col: Integer): Integer;
begin
  Result := FTablero[fila, col];
end;

function TDamas.TurnoActual: Integer;
begin
  Result := FTurno;
end;

end.

