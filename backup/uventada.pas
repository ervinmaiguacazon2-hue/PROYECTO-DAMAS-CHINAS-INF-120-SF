unit uventada;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Grids,
  StdCtrls, Types, udamas;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    StringGrid1: TStringGrid;
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure StringGrid1DrawCell(Sender: TObject; aCol, aRow: Integer;
      aRect: TRect; aState: TGridDrawState);
    procedure StringGrid1SelectCell(Sender: TObject; aCol, aRow: Integer;
      var CanSelect: Boolean);
  private
    Juego:TDamas;
    SelFi,SelCo:Integer;
    HaySel:Boolean;
    FinJuego:Boolean;
    Vic1,Vic2:Integer;
    procedure actTurn;
    procedure CamTurn;
    procedure ActMarcador;
    procedure VerGanador;
    procedure Reiniciar;
  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

{ TForm1 }

procedure TForm1.StringGrid1DrawCell(Sender: TObject; aCol, aRow: Integer;
  aRect: TRect; aState: TGridDrawState);
var
  v,cx,cy:Integer;
begin
  with StringGrid1.Canvas do
  begin
    // Restablecer lápiz y pincel (evita arrastrar el estilo de la selección)
    Pen.Style:=psSolid;
    Pen.Color:=clBlack;
    Pen.Width:=1;
    Brush.Style:=bsSolid;
    // Fondo de la casilla
    if(aRow+aCol)mod 2=0 then
      Brush.Color:=clCream
    else
      Brush.Color:=clMaroon;
    FillRect(aRect);
    // Fichas
    v:=Juego.Casilla(aRow,aCol);
    if(v=1)or(v=3)then
    begin
      Brush.Color:=clWhite;
      Ellipse(aRect.Left+6,aRect.Top+6,aRect.Right-6,aRect.Bottom-6);
    end
    else if(v=2)or(v=4)then
    begin
      Brush.Color:=clBlack;
      Ellipse(aRect.Left+6,aRect.Top+6,aRect.Right-6,aRect.Bottom-6);
    end;
    // Marca central si es Reina (3 o 4)
    if(v=3)or(v=4)then
    begin
      Brush.Color:=clYellow;
      Ellipse(aRect.Left+17,aRect.Top+17,aRect.Right-17,aRect.Bottom-17);
    end;
    // Resaltar ficha seleccionada (solo el borde, sin tapar la ficha)
    if HaySel and(aRow=SelFi)and(aCol=SelCo)then
    begin
      Pen.Color:=clYellow;
      Pen.Width:=3;
      Brush.Style:=bsClear;
      Rectangle(aRect.Left+2,aRect.Top+2,aRect.Right-2,aRect.Bottom-2);
      Brush.Style:=bsSolid;
      Pen.Width:=1;
    end;
    // Ficha rival que omitió capturar: aro rojo (se puede soplar con un clic)
    if Juego.PuedeSoplar(aRow,aCol) then
    begin
      Pen.Color:=clRed;
      Pen.Width:=3;
      Brush.Style:=bsClear;
      Ellipse(aRect.Left+3,aRect.Top+3,aRect.Right-3,aRect.Bottom-3);
      Brush.Style:=bsSolid;
      Pen.Width:=1;
    end;
    // Puntos pequeños en las casillas a las que se puede mover la ficha seleccionada
    if HaySel and Juego.MovimientoValido(SelFi, SelCo, aRow, aCol) then
    begin
      cx:=(aRect.Left+aRect.Right)div 2;
      cy:=(aRect.Top+aRect.Bottom)div 2;
      Pen.Color:=clBlack;
      Brush.Color:=clLime;
      Ellipse(cx-6,cy-6,cx+6,cy+6);
    end;
  end;
end;

procedure TForm1.actTurn;
var
  s: string;
begin
  if Juego.TurnoActual=1 then
    s:='TURNO:JUGADOR 1'
  else
    s:='TURNO:JUGADOR 2';
  if Juego.HaySoplo then
    s:=s+' (PUEDE SOPLAR)';
  Label2.Caption:=s;
end;

procedure TForm1.CamTurn;
begin
  if FinJuego then Exit;
  Juego.OmitirTurno; // si omite capturas, el rival podrá soplar
  HaySel:=False;
  actTurn;
  StringGrid1.Invalidate;
  VerGanador;
end;

procedure TForm1.ActMarcador;
begin
  Label3.Caption:='JUGADOR 1: '+IntToStr(Vic1);
  Label4.Caption:='JUGADOR 2: '+IntToStr(Vic2);
end;

// Comprueba si el jugador que debe mover ya no puede: entonces pierde
procedure TForm1.VerGanador;
var
  g:Integer;
begin
  g:=Juego.Ganador;
  if g=0 then Exit;
  FinJuego:=True;
  HaySel:=False;
  if g=1 then
    Inc(Vic1)
  else
    Inc(Vic2);
  ActMarcador;
  StringGrid1.Repaint;
  ShowMessage('GANO EL JUGADOR: '+IntToStr(g));
end;

procedure TForm1.Reiniciar;
begin
  Juego.Inicializar;
  SelFi:=-1;
  SelCo:=-1;
  HaySel:=False;
  FinJuego:=False;
  actTurn;
  StringGrid1.Invalidate;
end;

procedure TForm1.StringGrid1SelectCell(Sender: TObject; aCol, aRow: Integer;
  var CanSelect: Boolean);
begin
  CanSelect:=True;
  if FinJuego then Exit; // partida terminada: esperar a reiniciar
  // Soplar: clic en una ficha rival marcada en rojo
  if Juego.PuedeSoplar(aRow, aCol) then
  begin
    Juego.Soplar(aRow,aCol);
    HaySel:=False;
    actTurn;
    StringGrid1.Invalidate;
    VerGanador;
    Exit;
  end;

  if HaySel and Juego.Mover(SelFi,SelCo,aRow,aCol)then
  begin
    // 2do clic: movimiento válido realizado
    HaySel:=Juego.EnCadena; // si puede seguir capturando, queda seleccionada
    if HaySel then
    begin
      SelFi:=Juego.CadFila;
      SelCo:=Juego.CadCol;
    end;
    actTurn;
    VerGanador;
  end
  else if not Juego.EnCadena then
  begin
    // En captura múltiple no se puede cambiar de ficha ni cancelar
    if Juego.EsPropia(Juego.Casilla(aRow,aCol))then
    begin
      // 1er clic (o cambio de ficha): seleccionar ficha propia del turno
      SelFi:=aRow;
      SelCo:=aCol;
      HaySel:=True;
    end
    else
      HaySel:=False; // destino inválido: cancelar selección
  end;
  StringGrid1.Invalidate;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  StringGrid1.ColCount:=8;
  StringGrid1.RowCount:=8;
  StringGrid1.DefaultColWidth:=50;
  StringGrid1.DefaultRowHeight:=50;
  StringGrid1.Width:=(StringGrid1.ColCount*StringGrid1.DefaultColWidth)+4;
  StringGrid1.Height:=(StringGrid1.RowCount*StringGrid1.DefaultRowHeight)+4;
  // CENTRAR
  Position:=poScreenCenter;
  // inicializar piezas
  Juego:=TDamas.Create;
  SelFi:=-1;
  SelCo:=-1;
  HaySel:=False;
  FinJuego:=False;
  Vic1:=0;
  Vic2:=0;
  ActMarcador;
  actTurn;
end;

procedure TForm1.Button2Click(Sender: TObject);
begin
  CamTurn;
end;

procedure TForm1.Button3Click(Sender: TObject);
begin
  Reiniciar;
end;

procedure TForm1.Button1Click(Sender: TObject);
begin
  Close;
end;

end.

