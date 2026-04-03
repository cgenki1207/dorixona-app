unit uStockIn;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, FireDAC.Comp.Client, uDatabase;

type
  TfrmStockIn = class(TFrame)
    procedure FrameCreate(Sender: TObject);
  private
    Grid: TStringGrid;
    cbbProduct: TComboBox;
    cbbEntryUnit: TComboBox;
    edtQty: TEdit;
    edtPrice: TEdit;
    edtConv: TEdit;
    edtExpiry: TEdit;
    btnAdd: TButton;
    lblMsg: TLabel;
    procedure LoadProducts;
    procedure cbbProductChange(Sender: TObject);
    procedure btnAddClick(Sender: TObject);
  public
    procedure LoadData;
  end;

implementation

{$R *.dfm}

uses uMain;

procedure TfrmStockIn.FrameCreate(Sender: TObject);
var
  pnlTop, pnlForm, pnlList: TPanel;
  lblH: TLabel;

  function MkLbl(P: TWinControl; const C: string; L,T: Integer): TLabel;
  begin
    Result := TLabel.Create(Self); Result.Parent := P;
    Result.Caption := C; Result.Left := L; Result.Top := T;
    Result.Font.Size := 8; Result.Font.Color := $FF555555;
  end;

  function MkEdit(P: TWinControl; L,T,W: Integer; const Hint:string=''): TEdit;
  begin
    Result := TEdit.Create(Self); Result.Parent := P;
    Result.Left := L; Result.Top := T; Result.Width := W; Result.Height := 28;
    if Hint <> '' then Result.TextHint := Hint;
  end;

begin
  Color := $FFF5F7FA;

  pnlTop := TPanel.Create(Self); pnlTop.Parent := Self;
  pnlTop.Align := alTop; pnlTop.Height := 60;
  pnlTop.Color := clWhite; pnlTop.BevelOuter := bvNone;
  lblH := TLabel.Create(Self); lblH.Parent := pnlTop;
  lblH.Caption := 'Kirim qo''shish (Stock In)';
  lblH.Left:=20; lblH.Top:=18; lblH.Font.Size:=15; lblH.Font.Style:=[fsBold];

  pnlForm := TPanel.Create(Self); pnlForm.Parent := Self;
  pnlForm.Align := alLeft; pnlForm.Width := 300;
  pnlForm.Color := clWhite; pnlForm.BevelOuter := bvNone;

  MkLbl(pnlForm, 'Mahsulot', 12, 16);
  cbbProduct := TComboBox.Create(Self); cbbProduct.Parent := pnlForm;
  cbbProduct.Left:=12; cbbProduct.Top:=34; cbbProduct.Width:=270; cbbProduct.Style:=csDropDownList;
  cbbProduct.OnChange := cbbProductChange;

  MkLbl(pnlForm, 'Birlik turi', 12, 74);
  cbbEntryUnit := TComboBox.Create(Self); cbbEntryUnit.Parent := pnlForm;
  cbbEntryUnit.Left:=12; cbbEntryUnit.Top:=92; cbbEntryUnit.Width:=270; cbbEntryUnit.Style:=csDropDownList;

  MkLbl(pnlForm, 'Miqdor', 12, 132);
  edtQty := MkEdit(pnlForm, 12, 150, 130, '0');

  MkLbl(pnlForm, 'Konversiya (1 katta = ? kichik)', 148, 132);
  edtConv := MkEdit(pnlForm, 148, 150, 132, '1');

  MkLbl(pnlForm, 'Narx (kichik birlik uchun, so''m)', 12, 190);
  edtPrice := MkEdit(pnlForm, 12, 208, 270, '0.00');

  MkLbl(pnlForm, 'Yaroqlilik muddati (KK.OO.YYYY)', 12, 248);
  edtExpiry := MkEdit(pnlForm, 12, 266, 270, 'ixtiyoriy');

  btnAdd := TButton.Create(Self); btnAdd.Parent := pnlForm;
  btnAdd.Caption := 'Kirimni saqlash';
  btnAdd.Left:=12; btnAdd.Top:=310; btnAdd.Width:=270; btnAdd.Height:=36;
  btnAdd.Font.Size:=10; btnAdd.Font.Style:=[fsBold];
  btnAdd.OnClick := btnAddClick;

  lblMsg := TLabel.Create(Self); lblMsg.Parent := pnlForm;
  lblMsg.Left:=12; lblMsg.Top:=358; lblMsg.Width:=270; lblMsg.WordWrap:=True;

  pnlList := TPanel.Create(Self); pnlList.Parent := Self;
  pnlList.Align := alClient; pnlList.Color:=$FFF5F7FA; pnlList.BevelOuter:=bvNone;

  Grid := TStringGrid.Create(Self); Grid.Parent := pnlList;
  Grid.Left:=12; Grid.Top:=12;
  Grid.Width:=pnlList.Width-24; Grid.Height:=pnlList.Height-24;
  Grid.Anchors:=[akLeft,akTop,akRight,akBottom];
  Grid.FixedRows:=1; Grid.ColCount:=7; Grid.RowCount:=2; Grid.RowHeights[0]:=32;
  Grid.Options := Grid.Options + [goRowSelect] - [goEditing];
  Grid.Cells[0,0]:='№'; Grid.ColWidths[0]:=35;
  Grid.Cells[1,0]:='Mahsulot'; Grid.ColWidths[1]:=220;
  Grid.Cells[2,0]:='Kirim miqdori'; Grid.ColWidths[2]:=120;
  Grid.Cells[3,0]:='Narx'; Grid.ColWidths[3]:=120;
  Grid.Cells[4,0]:='Qoldiq'; Grid.ColWidths[4]:=100;
  Grid.Cells[5,0]:='Koef.'; Grid.ColWidths[5]:=70;
  Grid.Cells[6,0]:='Muddati'; Grid.ColWidths[6]:=120;
end;

procedure TfrmStockIn.cbbProductChange(Sender: TObject);
var Q: TFDQuery; ProdId: Integer;
begin
  cbbEntryUnit.Items.Clear;
  if cbbProduct.ItemIndex < 0 then Exit;
  ProdId := Integer(cbbProduct.Items.Objects[cbbProduct.ItemIndex]);
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text :=
      'SELECT u1.id as bid, u1.name as bn, u2.id as sid, u2.name as sn ' +
      'FROM products p LEFT JOIN units u1 ON p.big_unit_id=u1.id ' +
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id WHERE p.id=:id';
    Q.ParamByName('id').AsInteger := ProdId;
    Q.Open;
    if not Q.IsEmpty then
    begin
      cbbEntryUnit.Items.AddObject(Q.FieldByName('bn').AsString + ' (Katta)', TObject(Q.FieldByName('bid').AsInteger));
      cbbEntryUnit.Items.AddObject(Q.FieldByName('sn').AsString + ' (Kichik)', TObject(Q.FieldByName('sid').AsInteger));
      cbbEntryUnit.ItemIndex := 0;
    end;
  finally
    Q.Free;
  end;
end;

procedure TfrmStockIn.LoadProducts;
var Q: TFDQuery;
begin
  cbbProduct.Items.Clear;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text := 'SELECT id, name FROM products ORDER BY name';
    Q.Open;
    while not Q.Eof do
    begin
      cbbProduct.Items.AddObject(Q.FieldByName('name').AsString,
        TObject(Q.FieldByName('id').AsInteger));
      Q.Next;
    end;
    if cbbProduct.Items.Count > 0 then
    begin
      cbbProduct.ItemIndex := 0;
      cbbProductChange(nil);
    end;
  finally
    Q.Free;
  end;
end;

procedure TfrmStockIn.LoadData;
var Q: TFDQuery; Row: Integer;
begin
  LoadProducts;
  Row := 1;
  Grid.RowCount := 2;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text :=
      'SELECT s.id, p.name, s.entered_quantity, s.entered_price, s.remaining_quantity, ' +
      '       s.conversion_rate, s.expiration_date, s.is_big_unit,' +
      '       u1.name as bu, u2.name as su ' +
      'FROM stock_in s JOIN products p ON s.product_id=p.id ' +
      'LEFT JOIN units u1 ON p.big_unit_id=u1.id ' +
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id ' +
      'ORDER BY s.id DESC';
    Q.Open;
    while not Q.Eof do
    begin
      if Row >= Grid.RowCount then Grid.RowCount := Row + 1;
      Grid.RowHeights[Row] := 26;
      var IsBig := Q.FieldByName('is_big_unit').AsInteger = 1;
      var UnitName := IfThen(IsBig, Q.FieldByName('bu').AsString, Q.FieldByName('su').AsString);
      Grid.Cells[0,Row] := IntToStr(Row);
      Grid.Cells[1,Row] := Q.FieldByName('name').AsString;
      Grid.Cells[2,Row] := FormatFloat('#,##0.##', Q.FieldByName('entered_quantity').AsFloat) + ' ' + UnitName;
      Grid.Cells[3,Row] := FormatFloat('#,##0', Q.FieldByName('entered_price').AsFloat) + ' so''m';
      Grid.Cells[4,Row] := FormatFloat('#,##0', Q.FieldByName('remaining_quantity').AsFloat) + ' dona';
      Grid.Cells[5,Row] := '1:' + FormatFloat('##0', Q.FieldByName('conversion_rate').AsFloat);
      Grid.Cells[6,Row] := Q.FieldByName('expiration_date').AsString;
      Grid.Objects[0,Row] := TObject(Q.FieldByName('id').AsInteger);
      Inc(Row); Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TfrmStockIn.btnAddClick(Sender: TObject);
var
  Q: TFDQuery;
  ProdId, IsBig: Integer;
  Qty, Price, Conv, QtyInSmall, PricePerSmall, EnteredPrice: Double;
begin
  if cbbProduct.ItemIndex < 0 then begin lblMsg.Caption:='Mahsulotni tanlang!'; Exit; end;
  Qty := StrToFloatDef(edtQty.Text, 0);
  Price := StrToFloatDef(edtPrice.Text, 0);
  Conv := StrToFloatDef(edtConv.Text, 1);
  if (Qty <= 0) or (Price <= 0) then begin lblMsg.Caption:='Miqdor va narxni to''g''ri kiriting!'; Exit; end;

  ProdId := Integer(cbbProduct.Items.Objects[cbbProduct.ItemIndex]);
  IsBig := IfThen(Pos('(Katta)', cbbEntryUnit.Items[cbbEntryUnit.ItemIndex]) > 0, 1, 0);

  if IsBig = 1 then
  begin
    QtyInSmall := Qty * Conv;
    PricePerSmall := Price / Conv;
    EnteredPrice := Price;
  end
  else
  begin
    QtyInSmall := Qty;
    PricePerSmall := Price;
    EnteredPrice := Price;
    Conv := 1;
  end;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text :=
      'INSERT INTO stock_in (product_id, quantity, purchase_price_per_small, remaining_quantity, ' +
      '  conversion_rate, is_big_unit, entered_quantity, entered_price, expiration_date) ' +
      'VALUES (:pid,:qty,:pps,:rem,:conv,:ibu,:eq,:ep,:exp)';
    Q.ParamByName('pid').AsInteger := ProdId;
    Q.ParamByName('qty').AsFloat := QtyInSmall;
    Q.ParamByName('pps').AsFloat := PricePerSmall;
    Q.ParamByName('rem').AsFloat := QtyInSmall;
    Q.ParamByName('conv').AsFloat := Conv;
    Q.ParamByName('ibu').AsInteger := IsBig;
    Q.ParamByName('eq').AsFloat := Qty;
    Q.ParamByName('ep').AsFloat := EnteredPrice;
    Q.ParamByName('exp').AsString := Trim(edtExpiry.Text);
    Q.ExecSQL;

    // Update product quantity
    FDConn.ExecSQL(
      'UPDATE products SET current_quantity = current_quantity + ' + FloatToStr(QtyInSmall) +
      ' WHERE id = ' + IntToStr(ProdId));

    lblMsg.Caption := 'Kirim saqlandi!'; lblMsg.Font.Color := CLR_GREEN;
    edtQty.Text := ''; edtPrice.Text := ''; edtConv.Text := '1'; edtExpiry.Text := '';
    LoadData;
  except on E: Exception do
  begin
    lblMsg.Caption := 'Xato: ' + E.Message; lblMsg.Font.Color := CLR_RED;
  end;
  end;
  Q.Free;
end;

end.
