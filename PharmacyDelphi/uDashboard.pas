unit uDashboard;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls,
  FireDAC.Comp.Client, uDatabase;

type
  TfrmDashboard = class(TFrame)
    procedure FrameCreate(Sender: TObject);
  private
    pnlHeader: TPanel;
    lblTitle: TLabel;
    pnlCards: TPanel;
    procedure CreateStatCard(AParent: TPanel; const ATitle, AValue: string;
      AColor: TColor; ALeft, ATop, AWidth, AHeight: Integer): TPanel;
  public
    procedure LoadData;
  end;

implementation

{$R *.dfm}

uses uMain;

procedure TfrmDashboard.FrameCreate(Sender: TObject);
begin
  Color := $FFF5F7FA;

  pnlHeader := TPanel.Create(Self);
  pnlHeader.Parent := Self;
  pnlHeader.Align := alTop;
  pnlHeader.Height := 70;
  pnlHeader.Color := $FFFFFFFF;
  pnlHeader.BevelOuter := bvNone;

  lblTitle := TLabel.Create(Self);
  lblTitle.Parent := pnlHeader;
  lblTitle.Caption := 'Bosh Sahifa – Statistika';
  lblTitle.Left := 24;
  lblTitle.Top := 22;
  lblTitle.Font.Size := 16;
  lblTitle.Font.Style := [fsBold];
  lblTitle.Font.Color := $FF2C3E50;

  pnlCards := TPanel.Create(Self);
  pnlCards.Parent := Self;
  pnlCards.Align := alClient;
  pnlCards.Color := $FFF5F7FA;
  pnlCards.BevelOuter := bvNone;
end;

function FormatMoney(V: Double): string;
begin
  Result := FormatFloat('#,##0', V) + ' so''m';
end;

procedure TfrmDashboard.CreateStatCard(AParent: TPanel; const ATitle, AValue: string;
  AColor: TColor; ALeft, ATop, AWidth, AHeight: Integer): TPanel;
var
  Pnl: TPanel;
  lblT, lblV: TLabel;
begin
  Pnl := TPanel.Create(Self);
  Pnl.Parent := AParent;
  Pnl.Left := ALeft;
  Pnl.Top := ATop;
  Pnl.Width := AWidth;
  Pnl.Height := AHeight;
  Pnl.Color := AColor;
  Pnl.BevelOuter := bvNone;
  Pnl.ParentBackground := False;

  lblV := TLabel.Create(Self);
  lblV.Parent := Pnl;
  lblV.Caption := AValue;
  lblV.Font.Size := 20;
  lblV.Font.Style := [fsBold];
  lblV.Font.Color := $FF2C3E50;
  lblV.Left := 20;
  lblV.Top := 20;

  lblT := TLabel.Create(Self);
  lblT.Parent := Pnl;
  lblT.Caption := ATitle;
  lblT.Font.Size := 9;
  lblT.Font.Color := $FF7F8C8D;
  lblT.Left := 20;
  lblT.Top := 52;

  Result := Pnl;
end;

procedure TfrmDashboard.LoadData;
var
  Q: TFDQuery;
  TotalProducts, TotalOut: Integer;
  TotalBalance: Double;
  CardW, CardH, Margin, Col, Row: Integer;
begin
  // Clear old cards
  for var I := pnlCards.ControlCount - 1 downto 0 do
    pnlCards.Controls[I].Free;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;

    // Total products
    Q.SQL.Text := 'SELECT COUNT(*) FROM products';
    Q.Open; TotalProducts := Q.Fields[0].AsInteger; Q.Close;

    // Total balance value
    Q.SQL.Text :=
      'SELECT COALESCE(SUM(s.remaining_quantity * s.purchase_price_per_small),0) FROM stock_in s';
    Q.Open; TotalBalance := Q.Fields[0].AsFloat; Q.Close;

    // Total stock‑outs this month
    Q.SQL.Text :=
      'SELECT COUNT(*) FROM stock_out_header WHERE strftime(''%Y-%m'',date) = strftime(''%Y-%m'',''now'')';
    Q.Open; TotalOut := Q.Fields[0].AsInteger; Q.Close;
  finally
    Q.Free;
  end;

  CardW := (pnlCards.Width - 80) div 3;
  CardH := 90;
  Margin := 20;

  CreateStatCard(pnlCards, 'Jami mahsulotlar', IntToStr(TotalProducts) + ' tur',
    $FFFFFFFF, Margin, Margin, CardW, CardH);
  CreateStatCard(pnlCards, 'Ombor qiymati', FormatMoney(TotalBalance),
    $FFFFFFFF, Margin + CardW + Margin, Margin, CardW, CardH);
  CreateStatCard(pnlCards, 'Bu oygi chiqimlar', IntToStr(TotalOut) + ' ta talabnoma',
    $FFFFFFFF, Margin + (CardW + Margin)*2, Margin, CardW, CardH);
end;

end.
