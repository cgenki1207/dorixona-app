unit uReports;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, FireDAC.Comp.Client, uDatabase;

type
  TfrmReports = class(TFrame)
    procedure FrameCreate(Sender: TObject);
  private
    GridHeaders: TStringGrid;
    GridItems: TStringGrid;
    lblSummary: TLabel;
  public
    procedure LoadData;
    procedure LoadDetail(HeaderId: Integer);
  end;

implementation

{$R *.dfm}

uses uMain, uNumberToWords;

procedure TfrmReports.FrameCreate(Sender: TObject);
var pnlTop, pnlLeft, pnlRight: TPanel; lblH, lblDet: TLabel;
begin
  Color:=$FFF5F7FA;
  pnlTop:=TPanel.Create(Self); pnlTop.Parent:=Self;
  pnlTop.Align:=alTop; pnlTop.Height:=60; pnlTop.Color:=clWhite; pnlTop.BevelOuter:=bvNone;
  lblH:=TLabel.Create(Self); lblH.Parent:=pnlTop;
  lblH.Caption:='Hisobotlar – Barcha talabnomalar'; lblH.Left:=20; lblH.Top:=18;
  lblH.Font.Size:=15; lblH.Font.Style:=[fsBold];

  pnlLeft:=TPanel.Create(Self); pnlLeft.Parent:=Self;
  pnlLeft.Align:=alLeft; pnlLeft.Width:=500; pnlLeft.Color:=$FFF5F7FA; pnlLeft.BevelOuter:=bvNone;

  GridHeaders:=TStringGrid.Create(Self); GridHeaders.Parent:=pnlLeft;
  GridHeaders.Left:=8; GridHeaders.Top:=8;
  GridHeaders.Width:=pnlLeft.Width-16; GridHeaders.Height:=pnlLeft.Height-16;
  GridHeaders.Anchors:=[akLeft,akTop,akRight,akBottom];
  GridHeaders.FixedRows:=1; GridHeaders.RowCount:=2; GridHeaders.ColCount:=5;
  GridHeaders.Options:=GridHeaders.Options+[goRowSelect]-[goEditing];
  GridHeaders.RowHeights[0]:=30;
  GridHeaders.Cells[0,0]:='№'; GridHeaders.ColWidths[0]:=35;
  GridHeaders.Cells[1,0]:='Sana'; GridHeaders.ColWidths[1]:=100;
  GridHeaders.Cells[2,0]:='Hujjat №'; GridHeaders.ColWidths[2]:=90;
  GridHeaders.Cells[3,0]:='Bo''lim'; GridHeaders.ColWidths[3]:=160;
  GridHeaders.Cells[4,0]:='Jami summa'; GridHeaders.ColWidths[4]:=140;
  GridHeaders.OnSelectCell := procedure(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean)
  begin
    if ARow>0 then
      LoadDetail(Integer(GridHeaders.Objects[0,ARow]));
  end;

  pnlRight:=TPanel.Create(Self); pnlRight.Parent:=Self;
  pnlRight.Align:=alClient; pnlRight.Color:=$FFF5F7FA; pnlRight.BevelOuter:=bvNone;

  lblDet:=TLabel.Create(Self); lblDet.Parent:=pnlRight;
  lblDet.Caption:='Talabnoma tafsiloti:'; lblDet.Left:=8; lblDet.Top:=8; lblDet.Font.Style:=[fsBold];

  GridItems:=TStringGrid.Create(Self); GridItems.Parent:=pnlRight;
  GridItems.Left:=8; GridItems.Top:=28;
  GridItems.Width:=pnlRight.Width-16; GridItems.Height:=pnlRight.Height-80;
  GridItems.Anchors:=[akLeft,akTop,akRight,akBottom];
  GridItems.FixedRows:=1; GridItems.RowCount:=2; GridItems.ColCount:=6;
  GridItems.Options:=GridItems.Options+[goRowSelect]-[goEditing];
  GridItems.RowHeights[0]:=30;
  GridItems.Cells[0,0]:='№'; GridItems.ColWidths[0]:=30;
  GridItems.Cells[1,0]:='Mahsulot'; GridItems.ColWidths[1]:=180;
  GridItems.Cells[2,0]:='Birlik'; GridItems.ColWidths[2]:=80;
  GridItems.Cells[3,0]:='Miqdor'; GridItems.ColWidths[3]:=80;
  GridItems.Cells[4,0]:='Narx'; GridItems.ColWidths[4]:=100;
  GridItems.Cells[5,0]:='Jami'; GridItems.ColWidths[5]:=120;

  lblSummary:=TLabel.Create(Self); lblSummary.Parent:=pnlRight;
  lblSummary.Left:=8; lblSummary.Top:=pnlRight.Height-40;
  lblSummary.Anchors:=[akLeft,akBottom]; lblSummary.Font.Size:=10; lblSummary.Font.Style:=[fsBold];
end;

procedure TfrmReports.LoadData;
var Q: TFDQuery; Row: Integer;
begin
  Row:=1; GridHeaders.RowCount:=2;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:=
      'SELECT h.id,h.date,h.doc_number,d.name as dn,h.total_amount '+
      'FROM stock_out_header h JOIN departments d ON h.department_id=d.id '+
      'ORDER BY h.id DESC';
    Q.Open;
    while not Q.Eof do
    begin
      if Row>=GridHeaders.RowCount then GridHeaders.RowCount:=Row+1;
      GridHeaders.RowHeights[Row]:=26;
      GridHeaders.Cells[0,Row]:=IntToStr(Row);
      GridHeaders.Cells[1,Row]:=Q.FieldByName('date').AsString;
      GridHeaders.Cells[2,Row]:='#'+Q.FieldByName('doc_number').AsString;
      GridHeaders.Cells[3,Row]:=Q.FieldByName('dn').AsString;
      GridHeaders.Cells[4,Row]:=FormatFloat('#,##0',Q.FieldByName('total_amount').AsFloat)+' so''m';
      GridHeaders.Objects[0,Row]:=TObject(Q.FieldByName('id').AsInteger);
      Inc(Row); Q.Next;
    end;
  finally Q.Free; end;
end;

procedure TfrmReports.LoadDetail(HeaderId: Integer);
var Q: TFDQuery; Row: Integer; Total: Double;
begin
  Row:=1; GridItems.RowCount:=2; Total:=0;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:=
      'SELECT i.*,p.name as pn,u1.name as bu,u2.name as su,'+
      '(SELECT s.conversion_rate FROM stock_in s JOIN stock_out_batch_usage bu2 ON s.id=bu2.stock_in_id '+
      'WHERE bu2.stock_out_item_id=i.id LIMIT 1) as cr '+
      'FROM stock_out_items i JOIN products p ON i.product_id=p.id '+
      'LEFT JOIN units u1 ON p.big_unit_id=u1.id '+
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id '+
      'WHERE i.header_id=:hid';
    Q.ParamByName('hid').AsInteger:=HeaderId;
    Q.Open;
    while not Q.Eof do
    begin
      if Row>=GridItems.RowCount then GridItems.RowCount:=Row+1;
      GridItems.RowHeights[Row]:=26;
      var IsBig:=Q.FieldByName('is_big_unit').AsInteger=1;
      var Conv:=Q.FieldByName('cr').AsFloat; if Conv=0 then Conv:=1;
      var UN:=IfThen(IsBig,Q.FieldByName('bu').AsString,Q.FieldByName('su').AsString);
      var GQ:=IfThen(IsBig,Q.FieldByName('given_qty').AsFloat/Conv,Q.FieldByName('given_qty').AsFloat);
      var TP:=Q.FieldByName('total_price').AsFloat;
      GridItems.Cells[0,Row]:=IntToStr(Row);
      GridItems.Cells[1,Row]:=Q.FieldByName('pn').AsString;
      GridItems.Cells[2,Row]:=UN;
      GridItems.Cells[3,Row]:=FormatFloat('#,##0.##',GQ);
      GridItems.Cells[4,Row]:=FormatFloat('#,##0',IfThen(GQ>0,TP/GQ,0))+' so''m';
      GridItems.Cells[5,Row]:=FormatFloat('#,##0',TP)+' so''m';
      Total:=Total+TP;
      Inc(Row); Q.Next;
    end;
  finally Q.Free; end;
  lblSummary.Caption:=Format('JAMI: %s (%s)',
    [FormatFloat('#,##0',Total), AmountToTextUz(Round(Total))]);
end;

end.
