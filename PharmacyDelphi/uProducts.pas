unit uProducts;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, FireDAC.Comp.Client, uDatabase;

type
  TfrmProducts = class(TFrame)
    procedure FrameCreate(Sender: TObject);
  private
    Grid: TStringGrid;
    edtSearch: TEdit;
    edtName: TEdit;
    cbbBigUnit: TComboBox;
    cbbSmallUnit: TComboBox;
    btnAdd: TButton;
    btnDelete: TButton;
    lblMsg: TLabel;
    procedure LoadUnitsToCombo;
    procedure btnAddClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure edtSearchChange(Sender: TObject);
  public
    procedure LoadData;
    procedure LoadFiltered(const Filter: string);
  end;

implementation

{$R *.dfm}

uses uMain;

procedure SetupGrid(G: TStringGrid);
begin
  G.FixedRows := 1;
  G.RowHeights[0] := 32;
  G.ColCount := 5;
  G.Cells[0,0] := '№';
  G.Cells[1,0] := 'Mahsulot nomi';
  G.Cells[2,0] := 'Katta birlik';
  G.Cells[3,0] := 'Kichik birlik';
  G.Cells[4,0] := 'Qoldiq (dona)';
  G.ColWidths[0] := 40;
  G.ColWidths[1] := 280;
  G.ColWidths[2] := 120;
  G.ColWidths[3] := 120;
  G.ColWidths[4] := 130;
  G.Options := G.Options + [goRowSelect] - [goEditing];
  G.RowCount := 2;
end;

procedure TfrmProducts.FrameCreate(Sender: TObject);
var
  pnlTop, pnlForm, pnlList: TPanel;
  lblH, lblName, lblBig, lblSmall: TLabel;
begin
  Color := $FFF5F7FA;

  // Header
  pnlTop := TPanel.Create(Self);
  pnlTop.Parent := Self;
  pnlTop.Align := alTop;
  pnlTop.Height := 60;
  pnlTop.Color := clWhite;
  pnlTop.BevelOuter := bvNone;
  lblH := TLabel.Create(Self);
  lblH.Parent := pnlTop;
  lblH.Caption := 'Mahsulotlar (Ombor)';
  lblH.Left := 20; lblH.Top := 18;
  lblH.Font.Size := 15; lblH.Font.Style := [fsBold];

  // Left form panel
  pnlForm := TPanel.Create(Self);
  pnlForm.Parent := Self;
  pnlForm.Align := alLeft;
  pnlForm.Width := 280;
  pnlForm.Color := clWhite;
  pnlForm.BevelOuter := bvNone;
  pnlForm.Padding.SetBounds(12,12,12,12);

  lblName := TLabel.Create(Self); lblName.Parent := pnlForm;
  lblName.Caption := 'Mahsulot nomi'; lblName.Left:=12; lblName.Top:=20; lblName.Font.Size:=9;
  edtName := TEdit.Create(Self); edtName.Parent := pnlForm;
  edtName.Left := 12; edtName.Top := 38; edtName.Width := 240; edtName.Height := 28;

  lblBig := TLabel.Create(Self); lblBig.Parent := pnlForm;
  lblBig.Caption := 'Katta birlik (Upakovka)'; lblBig.Left:=12; lblBig.Top:=76; lblBig.Font.Size:=9;
  cbbBigUnit := TComboBox.Create(Self); cbbBigUnit.Parent := pnlForm;
  cbbBigUnit.Left := 12; cbbBigUnit.Top := 94; cbbBigUnit.Width := 240; cbbBigUnit.Style := csDropDownList;

  lblSmall := TLabel.Create(Self); lblSmall.Parent := pnlForm;
  lblSmall.Caption := 'Kichik birlik (Dona)'; lblSmall.Left:=12; lblSmall.Top:=130; lblSmall.Font.Size:=9;
  cbbSmallUnit := TComboBox.Create(Self); cbbSmallUnit.Parent := pnlForm;
  cbbSmallUnit.Left := 12; cbbSmallUnit.Top := 148; cbbSmallUnit.Width := 240; cbbSmallUnit.Style := csDropDownList;

  btnAdd := TButton.Create(Self); btnAdd.Parent := pnlForm;
  btnAdd.Caption := 'Qo''shish'; btnAdd.Left := 12; btnAdd.Top := 192;
  btnAdd.Width := 240; btnAdd.Height := 36;
  btnAdd.Font.Size := 10; btnAdd.Font.Style := [fsBold];
  btnAdd.OnClick := btnAddClick;

  lblMsg := TLabel.Create(Self); lblMsg.Parent := pnlForm;
  lblMsg.Left := 12; lblMsg.Top := 238; lblMsg.Width := 240;
  lblMsg.WordWrap := True; lblMsg.Font.Color := CLR_PRIMARY;

  // Right list panel
  pnlList := TPanel.Create(Self);
  pnlList.Parent := Self;
  pnlList.Align := alClient;
  pnlList.Color := $FFF5F7FA;
  pnlList.BevelOuter := bvNone;

  edtSearch := TEdit.Create(Self); edtSearch.Parent := pnlList;
  edtSearch.Left := 12; edtSearch.Top := 12; edtSearch.Width := 400; edtSearch.Height := 28;
  edtSearch.TextHint := 'Qidirish...';
  edtSearch.OnChange := edtSearchChange;

  btnDelete := TButton.Create(Self);
  btnDelete.Parent := pnlList;
  btnDelete.Caption := 'O''chirish'; btnDelete.Left:= 430; btnDelete.Top:=12;
  btnDelete.Width:=100; btnDelete.Height:=28; btnDelete.Font.Color:=CLR_RED;
  btnDelete.OnClick := btnDeleteClick;

  Grid := TStringGrid.Create(Self);
  Grid.Parent := pnlList;
  Grid.Left := 12; Grid.Top := 50;
  Grid.Width := pnlList.Width - 24;
  Grid.Height := pnlList.Height - 62;
  Grid.Anchors := [akLeft, akTop, akRight, akBottom];
  SetupGrid(Grid);
end;

procedure TfrmProducts.LoadUnitsToCombo;
var Q: TFDQuery;
begin
  cbbBigUnit.Items.Clear;
  cbbSmallUnit.Items.Clear;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text := 'SELECT id, name FROM units ORDER BY name';
    Q.Open;
    while not Q.Eof do
    begin
      cbbBigUnit.Items.AddObject(Q.FieldByName('name').AsString, TObject(Q.FieldByName('id').AsInteger));
      cbbSmallUnit.Items.AddObject(Q.FieldByName('name').AsString, TObject(Q.FieldByName('id').AsInteger));
      Q.Next;
    end;
    if cbbBigUnit.Items.Count > 0 then cbbBigUnit.ItemIndex := 0;
    if cbbSmallUnit.Items.Count > 0 then cbbSmallUnit.ItemIndex := Min(1, cbbSmallUnit.Items.Count-1);
  finally
    Q.Free;
  end;
end;

procedure TfrmProducts.LoadData;
begin
  LoadUnitsToCombo;
  LoadFiltered(edtSearch.Text);
end;

procedure TfrmProducts.LoadFiltered(const Filter: string);
var Q: TFDQuery; Row: Integer;
begin
  Row := 1;
  Grid.RowCount := 2;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text :=
      'SELECT p.id, p.name, u1.name as bu, u2.name as su, p.current_quantity ' +
      'FROM products p ' +
      'LEFT JOIN units u1 ON p.big_unit_id=u1.id ' +
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id ' +
      'WHERE LOWER(p.name) LIKE :f ORDER BY p.name';
    Q.ParamByName('f').AsString := '%' + LowerCase(Filter) + '%';
    Q.Open;
    while not Q.Eof do
    begin
      if Row >= Grid.RowCount then Grid.RowCount := Row + 1;
      Grid.RowHeights[Row] := 28;
      Grid.Cells[0,Row] := IntToStr(Row);
      Grid.Cells[1,Row] := Q.FieldByName('name').AsString;
      Grid.Cells[2,Row] := Q.FieldByName('bu').AsString;
      Grid.Cells[3,Row] := Q.FieldByName('su').AsString;
      Grid.Cells[4,Row] := FormatFloat('#,##0',Q.FieldByName('current_quantity').AsFloat);
      Grid.Objects[0,Row] := TObject(Q.FieldByName('id').AsInteger);
      Inc(Row); Q.Next;
    end;
    if Row = 1 then Grid.Cells[1,1] := '– Mahsulotlar yo''q –';
  finally
    Q.Free;
  end;
end;

procedure TfrmProducts.edtSearchChange(Sender: TObject);
begin
  LoadFiltered(edtSearch.Text);
end;

procedure TfrmProducts.btnAddClick(Sender: TObject);
var Q: TFDQuery; BigId, SmallId: Integer;
begin
  if Trim(edtName.Text) = '' then begin lblMsg.Caption:='Iltimos, nom kiriting!'; Exit; end;
  if cbbBigUnit.ItemIndex < 0 then begin lblMsg.Caption:='Katta birlikni tanlang!'; Exit; end;
  if cbbSmallUnit.ItemIndex < 0 then begin lblMsg.Caption:='Kichik birlikni tanlang!'; Exit; end;

  BigId   := Integer(cbbBigUnit.Items.Objects[cbbBigUnit.ItemIndex]);
  SmallId := Integer(cbbSmallUnit.Items.Objects[cbbSmallUnit.ItemIndex]);

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text :=
      'INSERT INTO products (name, big_unit_id, small_unit_id) VALUES (:n, :b, :s)';
    Q.ParamByName('n').AsString := Trim(edtName.Text);
    Q.ParamByName('b').AsInteger := BigId;
    Q.ParamByName('s').AsInteger := SmallId;
    try
      Q.ExecSQL;
      edtName.Text := '';
      lblMsg.Caption := 'Mahsulot qo''shildi!';
      lblMsg.Font.Color := CLR_GREEN;
      LoadData;
    except on E: Exception do
    begin
      lblMsg.Caption := 'Xato: ' + E.Message;
      lblMsg.Font.Color := CLR_RED;
    end;
    end;
  finally
    Q.Free;
  end;
end;

procedure TfrmProducts.btnDeleteClick(Sender: TObject);
var Id: Integer; Q: TFDQuery;
begin
  if Grid.Row < 1 then Exit;
  Id := Integer(Grid.Objects[0, Grid.Row]);
  if Id = 0 then Exit;
  if MessageDlg('Bu mahsulotni o''chirmoqchimisiz?', mtConfirmation, [mbYes,mbNo],0) <> mrYes then Exit;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text := 'DELETE FROM products WHERE id=:id';
    Q.ParamByName('id').AsInteger := Id;
    try
      Q.ExecSQL;
      lblMsg.Caption := 'O''chirildi.'; lblMsg.Font.Color := CLR_GREEN;
      LoadData;
    except on E: Exception do
    begin
      lblMsg.Caption := 'O''chirib bo''lmadi: ' + E.Message;
      lblMsg.Font.Color := CLR_RED;
    end;
    end;
  finally
    Q.Free;
  end;
end;

end.
