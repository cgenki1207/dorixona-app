unit uStockOut;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, Vcl.Dialogs,
  FireDAC.Comp.Client, uDatabase, uNumberToWords;

type
  TStockOutItem = record
    ProductId: Integer;
    ProductName: string;
    BigUnit: string;
    SmallUnit: string;
    RequestedQty: Double;
    GivenQty: Double;
    IsBig: Boolean;
    ConvRate: Double;
    TotalPrice: Double;
    PricePerUnit: Double;
  end;

  TfrmStockOut = class(TFrame)
    procedure FrameCreate(Sender: TObject);
  private
    // Stage 1: Form
    pnlStage1: TPanel;
    cbbDept: TComboBox;
    edtDate: TEdit;
    edtDocNum: TEdit;
    btnNext: TButton;

    // Stage 2: Add Items
    pnlStage2: TPanel;
    cbbProduct: TComboBox;
    cbbUnit: TComboBox;
    edtReqQty: TEdit;
    btnAddItem: TButton;
    GridItems: TStringGrid;
    lblTotal: TLabel;
    btnSave: TButton;
    btnBack: TButton;
    lblMsg: TLabel;

    FItems: array of TStockOutItem;
    FItemCount: Integer;

    procedure LoadDepartments;
    procedure LoadProducts;
    procedure cbbProductChange(Sender: TObject);
    procedure btnNextClick(Sender: TObject);
    procedure btnBackClick(Sender: TObject);
    procedure btnAddItemClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure RefreshItemGrid;
    function  CalcTotal: Double;
    procedure ExportToWord(HeaderId: Integer; const DeptName, DocNum, ADate: string);
  public
    procedure LoadData;
  end;

implementation

{$R *.dfm}

uses uMain;

procedure TfrmStockOut.FrameCreate(Sender: TObject);
var
  lblH, lbl: TLabel;
  pnlTop: TPanel;

  function MkLbl(P: TWinControl; const C:string; L,T:Integer):TLabel;
  begin
    Result:=TLabel.Create(Self); Result.Parent:=P;
    Result.Caption:=C; Result.Left:=L; Result.Top:=T;
    Result.Font.Size:=8;
  end;
  function MkEdit(P:TWinControl; L,T,W:Integer;const H:string=''):TEdit;
  begin
    Result:=TEdit.Create(Self); Result.Parent:=P;
    Result.Left:=L; Result.Top:=T; Result.Width:=W; Result.Height:=28;
    if H<>'' then Result.TextHint:=H;
  end;

begin
  Color := $FFF5F7FA;
  FItemCount := 0;
  SetLength(FItems, 0);

  pnlTop := TPanel.Create(Self); pnlTop.Parent:=Self;
  pnlTop.Align:=alTop; pnlTop.Height:=60; pnlTop.Color:=clWhite; pnlTop.BevelOuter:=bvNone;
  lblH:=TLabel.Create(Self); lblH.Parent:=pnlTop;
  lblH.Caption:='Chiqim – Talabnoma yaratish';
  lblH.Left:=20; lblH.Top:=18; lblH.Font.Size:=15; lblH.Font.Style:=[fsBold];

  // --- STAGE 1 ---
  pnlStage1 := TPanel.Create(Self); pnlStage1.Parent:=Self;
  pnlStage1.Align:=alClient; pnlStage1.Color:=clWhite; pnlStage1.BevelOuter:=bvNone;
  pnlStage1.Visible:=True;

  MkLbl(pnlStage1,'Bo''lim',20,20);
  cbbDept:=TComboBox.Create(Self); cbbDept.Parent:=pnlStage1;
  cbbDept.Left:=20; cbbDept.Top:=38; cbbDept.Width:=320; cbbDept.Style:=csDropDownList;

  MkLbl(pnlStage1,'Sana',360,20);
  edtDate:=MkEdit(pnlStage1,360,38,160);
  edtDate.Text:=FormatDateTime('dd.mm.yyyy',Now);

  MkLbl(pnlStage1,'Hujjat raqami',540,20);
  edtDocNum:=MkEdit(pnlStage1,540,38,200,'Avtomatik');

  btnNext:=TButton.Create(Self); btnNext.Parent:=pnlStage1;
  btnNext.Caption:='Keyingisi →'; btnNext.Left:=20; btnNext.Top:=90;
  btnNext.Width:=180; btnNext.Height:=36; btnNext.Font.Size:=10; btnNext.Font.Style:=[fsBold];
  btnNext.OnClick:=btnNextClick;

  // --- STAGE 2 ---
  pnlStage2:=TPanel.Create(Self); pnlStage2.Parent:=Self;
  pnlStage2.Align:=alClient; pnlStage2.Color:=$FFF5F7FA; pnlStage2.BevelOuter:=bvNone;
  pnlStage2.Visible:=False;

  // Top-left: add item form
  var pnlAddItem:=TPanel.Create(Self); pnlAddItem.Parent:=pnlStage2;
  pnlAddItem.Left:=0; pnlAddItem.Top:=0; pnlAddItem.Width:=320; pnlAddItem.Height:=230;
  pnlAddItem.Color:=clWhite; pnlAddItem.BevelOuter:=bvNone; pnlAddItem.Align:=alLeft;

  MkLbl(pnlAddItem,'Mahsulot',12,12);
  cbbProduct:=TComboBox.Create(Self); cbbProduct.Parent:=pnlAddItem;
  cbbProduct.Left:=12; cbbProduct.Top:=30; cbbProduct.Width:=290; cbbProduct.Style:=csDropDownList;
  cbbProduct.OnChange:=cbbProductChange;

  MkLbl(pnlAddItem,'Birlik',12,68);
  cbbUnit:=TComboBox.Create(Self); cbbUnit.Parent:=pnlAddItem;
  cbbUnit.Left:=12; cbbUnit.Top:=86; cbbUnit.Width:=290; cbbUnit.Style:=csDropDownList;

  MkLbl(pnlAddItem,'Talab miqdori',12,122);
  edtReqQty:=MkEdit(pnlAddItem,12,140,290,'0');

  btnAddItem:=TButton.Create(Self); btnAddItem.Parent:=pnlAddItem;
  btnAddItem.Caption:='+ Qo''shish'; btnAddItem.Left:=12; btnAddItem.Top:=180;
  btnAddItem.Width:=290; btnAddItem.Height:=34;
  btnAddItem.OnClick:=btnAddItemClick;

  // Right: items grid and totals
  var pnlRight:=TPanel.Create(Self); pnlRight.Parent:=pnlStage2;
  pnlRight.Align:=alClient; pnlRight.Color:=$FFF5F7FA; pnlRight.BevelOuter:=bvNone;

  GridItems:=TStringGrid.Create(Self); GridItems.Parent:=pnlRight;
  GridItems.Left:=12; GridItems.Top:=12;
  GridItems.Width:=pnlRight.Width-24; GridItems.Height:=pnlRight.Height-100;
  GridItems.Anchors:=[akLeft,akTop,akRight,akBottom];
  GridItems.FixedRows:=1; GridItems.RowCount:=2; GridItems.RowHeights[0]:=30;
  GridItems.ColCount:=6;
  GridItems.Options:=GridItems.Options+[goRowSelect]-[goEditing];
  GridItems.Cells[0,0]:='№'; GridItems.ColWidths[0]:=35;
  GridItems.Cells[1,0]:='Mahsulot'; GridItems.ColWidths[1]:=220;
  GridItems.Cells[2,0]:='Birlik'; GridItems.ColWidths[2]:=90;
  GridItems.Cells[3,0]:='Talab'; GridItems.ColWidths[3]:=70;
  GridItems.Cells[4,0]:='Narx/birlik'; GridItems.ColWidths[4]:=120;
  GridItems.Cells[5,0]:='Jami summa'; GridItems.ColWidths[5]:=150;

  lblMsg:=TLabel.Create(Self); lblMsg.Parent:=pnlRight;
  lblMsg.Left:=12; lblMsg.Top:=pnlRight.Height-80; lblMsg.Width:=600;
  lblMsg.Anchors:=[akLeft,akBottom];

  lblTotal:=TLabel.Create(Self); lblTotal.Parent:=pnlRight;
  lblTotal.Left:=12; lblTotal.Top:=pnlRight.Height-55; lblTotal.Width:=600;
  lblTotal.Font.Size:=11; lblTotal.Font.Style:=[fsBold];
  lblTotal.Anchors:=[akLeft,akBottom];
  lblTotal.Caption:='Jami: 0 so''m';

  btnBack:=TButton.Create(Self); btnBack.Parent:=pnlRight;
  btnBack.Caption:='← Orqaga'; btnBack.Left:=12; btnBack.Top:=pnlRight.Height-30;
  btnBack.Width:=120; btnBack.Height:=28; btnBack.Anchors:=[akLeft,akBottom];
  btnBack.OnClick:=btnBackClick;

  btnSave:=TButton.Create(Self); btnSave.Parent:=pnlRight;
  btnSave.Caption:='Saqlash va Word yuklash';
  btnSave.Left:=140; btnSave.Top:=pnlRight.Height-30;
  btnSave.Width:=220; btnSave.Height:=28; btnSave.Anchors:=[akLeft,akBottom];
  btnSave.Font.Style:=[fsBold];
  btnSave.OnClick:=btnSaveClick;
end;

procedure TfrmStockOut.LoadData;
begin
  LoadDepartments;
end;

procedure TfrmStockOut.LoadDepartments;
var Q: TFDQuery;
begin
  cbbDept.Items.Clear;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:='SELECT id,name FROM departments ORDER BY name';
    Q.Open;
    while not Q.Eof do
    begin
      cbbDept.Items.AddObject(Q.FieldByName('name').AsString,
        TObject(Q.FieldByName('id').AsInteger));
      Q.Next;
    end;
    if cbbDept.Items.Count>0 then cbbDept.ItemIndex:=0;
  finally Q.Free; end;
end;

procedure TfrmStockOut.LoadProducts;
var Q: TFDQuery;
begin
  cbbProduct.Items.Clear;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:='SELECT id,name FROM products ORDER BY name';
    Q.Open;
    while not Q.Eof do
    begin
      cbbProduct.Items.AddObject(Q.FieldByName('name').AsString,
        TObject(Q.FieldByName('id').AsInteger));
      Q.Next;
    end;
    if cbbProduct.Items.Count>0 then begin cbbProduct.ItemIndex:=0; cbbProductChange(nil); end;
  finally Q.Free; end;
end;

procedure TfrmStockOut.cbbProductChange(Sender: TObject);
var Q: TFDQuery; ProdId: Integer;
begin
  cbbUnit.Items.Clear;
  if cbbProduct.ItemIndex<0 then Exit;
  ProdId:=Integer(cbbProduct.Items.Objects[cbbProduct.ItemIndex]);
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:=
      'SELECT u1.name as bu, u2.name as su FROM products p '+
      'LEFT JOIN units u1 ON p.big_unit_id=u1.id '+
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id WHERE p.id=:id';
    Q.ParamByName('id').AsInteger:=ProdId;
    Q.Open;
    if not Q.IsEmpty then
    begin
      cbbUnit.Items.Add(Q.FieldByName('bu').AsString+' (Katta)');
      cbbUnit.Items.Add(Q.FieldByName('su').AsString+' (Kichik)');
      cbbUnit.ItemIndex:=0;
    end;
  finally Q.Free; end;
end;

procedure TfrmStockOut.btnNextClick(Sender: TObject);
var DocNum: string;
begin
  if cbbDept.ItemIndex<0 then begin ShowMessage('Bo''limni tanlang!'); Exit; end;
  // Auto doc number
  if Trim(edtDocNum.Text)='' then
  begin
    var V := QueryValue('SELECT COALESCE(MAX(CAST(doc_number AS INTEGER)),0)+1 FROM stock_out_header');
    if VarIsNull(V) then DocNum:='1' else DocNum:=VarToStr(V);
    edtDocNum.Text:=DocNum;
  end;
  FItemCount:=0; SetLength(FItems,0);
  pnlStage1.Visible:=False;
  pnlStage2.Visible:=True;
  LoadProducts;
  RefreshItemGrid;
end;

procedure TfrmStockOut.btnBackClick(Sender: TObject);
begin
  pnlStage2.Visible:=False;
  pnlStage1.Visible:=True;
end;

procedure TfrmStockOut.btnAddItemClick(Sender: TObject);
var
  Q: TFDQuery;
  ProdId: Integer;
  IsBig: Boolean;
  ReqQty, ConvR, TotalKg, TotalP, PriceU: Double;
  Item: TStockOutItem;
begin
  if cbbProduct.ItemIndex<0 then begin lblMsg.Caption:='Mahsulotni tanlang!'; Exit; end;
  ReqQty:=StrToFloatDef(edtReqQty.Text,0);
  if ReqQty<=0 then begin lblMsg.Caption:='Miqdorni kiriting!'; Exit; end;

  ProdId:=Integer(cbbProduct.Items.Objects[cbbProduct.ItemIndex]);
  IsBig:=Pos('(Katta)',cbbUnit.Items[cbbUnit.ItemIndex])>0;

  // Get FIFO price from available batches
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:=
      'SELECT s.id, s.remaining_quantity, s.purchase_price_per_small, s.conversion_rate, s.is_big_unit,' +
      '       u1.name as bu, u2.name as su '+
      'FROM stock_in s '+
      'JOIN products p ON s.product_id=p.id '+
      'LEFT JOIN units u1 ON p.big_unit_id=u1.id '+
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id '+
      'WHERE s.product_id=:id AND s.remaining_quantity>0 ORDER BY s.id';
    Q.ParamByName('id').AsInteger:=ProdId;
    Q.Open;

    if Q.IsEmpty then begin lblMsg.Caption:='Bu mahsulot omborda yo''q!'; Q.Free; Exit; end;

    Item.ProductId:=ProdId;
    Item.ProductName:=cbbProduct.Items[cbbProduct.ItemIndex];
    Item.IsBig:=IsBig;
    Item.RequestedQty:=ReqQty;
    Item.ConvRate:=Q.FieldByName('conversion_rate').AsFloat;
    Item.BigUnit:=Q.FieldByName('bu').AsString;
    Item.SmallUnit:=Q.FieldByName('su').AsString;

    // Convert requested to small units
    var NeedSmall: Double;
    if IsBig then NeedSmall:=ReqQty*Item.ConvRate else NeedSmall:=ReqQty;

    // Check stock
    var TotalAvail: Double:=0;
    var Cur: TFDQuery:=TFDQuery.Create(nil);
    try
      Cur.Connection:=FDConn;
      Cur.SQL.Text:='SELECT COALESCE(SUM(remaining_quantity),0) FROM stock_in WHERE product_id=:id AND remaining_quantity>0';
      Cur.ParamByName('id').AsInteger:=ProdId;
      Cur.Open;
      TotalAvail:=Cur.Fields[0].AsFloat;
    finally Cur.Free; end;

    if NeedSmall>TotalAvail then
    begin
      lblMsg.Caption:=Format('Omborda yetarli yo''q! Mavjud: %.2f dona',[TotalAvail]);
      lblMsg.Font.Color:=CLR_RED;
      Q.Free; Exit;
    end;

    // Calculate total price from FIFO batches
    TotalP:=0;
    var Remaining:=NeedSmall;
    Q.First;
    while not Q.Eof and (Remaining>0) do
    begin
      var Avail:=Q.FieldByName('remaining_quantity').AsFloat;
      var Use:=Min(Avail,Remaining);
      TotalP:=TotalP + Use*Q.FieldByName('purchase_price_per_small').AsFloat;
      Remaining:=Remaining-Use;
      Q.Next;
    end;

    Item.GivenQty:=NeedSmall;
    Item.TotalPrice:=TotalP;
    Item.PricePerUnit:=IfThen(ReqQty>0, TotalP/ReqQty, 0);
  finally Q.Free; end;

  // Add to list
  var OldLen:=Length(FItems);
  SetLength(FItems, OldLen+1);
  FItems[OldLen]:=Item;
  Inc(FItemCount);

  lblMsg.Caption:='Qo''shildi!'; lblMsg.Font.Color:=CLR_GREEN;
  edtReqQty.Text:='';
  RefreshItemGrid;
end;

procedure TfrmStockOut.RefreshItemGrid;
var I: Integer;
begin
  GridItems.RowCount:=Max(2, FItemCount+1);
  for I:=0 to FItemCount-1 do
  begin
    GridItems.RowHeights[I+1]:=26;
    GridItems.Cells[0,I+1]:=IntToStr(I+1);
    GridItems.Cells[1,I+1]:=FItems[I].ProductName;
    GridItems.Cells[2,I+1]:=IfThen(FItems[I].IsBig, FItems[I].BigUnit, FItems[I].SmallUnit);
    GridItems.Cells[3,I+1]:=FormatFloat('#,##0.##',FItems[I].RequestedQty);
    GridItems.Cells[4,I+1]:=FormatFloat('#,##0',FItems[I].PricePerUnit)+' so''m';
    GridItems.Cells[5,I+1]:=FormatFloat('#,##0',FItems[I].TotalPrice)+' so''m';
  end;
  var Tot:=CalcTotal;
  lblTotal.Caption:=Format('JAMI: %s (%s)',
    [FormatFloat('#,##0',Tot), AmountToTextUz(Round(Tot))]);
end;

function TfrmStockOut.CalcTotal: Double;
var I: Integer;
begin
  Result:=0;
  for I:=0 to FItemCount-1 do Result:=Result+FItems[I].TotalPrice;
end;

procedure TfrmStockOut.btnSaveClick(Sender: TObject);
var
  Q: TFDQuery;
  DeptId, HeaderId: Integer;
  DeptName, DocNum, ADate: string;
  Total: Double;
begin
  if FItemCount=0 then begin ShowMessage('Hech narsa qo''shilmagan!'); Exit; end;
  DeptId:=Integer(cbbDept.Items.Objects[cbbDept.ItemIndex]);
  DeptName:=cbbDept.Items[cbbDept.ItemIndex];
  DocNum:=edtDocNum.Text;
  ADate:=edtDate.Text;
  Total:=CalcTotal;

  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;

    // Insert header
    Q.SQL.Text:=
      'INSERT INTO stock_out_header (department_id, doc_number, date, total_amount) VALUES (:d,:dn,:dt,:ta)';
    Q.ParamByName('d').AsInteger:=DeptId;
    Q.ParamByName('dn').AsString:=DocNum;
    Q.ParamByName('dt').AsString:=ADate;
    Q.ParamByName('ta').AsFloat:=Total;
    Q.ExecSQL;

    Q.SQL.Text:='SELECT last_insert_rowid()'; Q.Open;
    HeaderId:=Q.Fields[0].AsInteger; Q.Close;

    // Insert items and update stock
    for var I:=0 to FItemCount-1 do
    begin
      Q.SQL.Text:=
        'INSERT INTO stock_out_items (header_id,product_id,requested_qty,given_qty,is_big_unit,price_at_sale,total_price) '+
        'VALUES (:h,:p,:rq,:gq,:ibu,:pa,:tp)';
      Q.ParamByName('h').AsInteger:=HeaderId;
      Q.ParamByName('p').AsInteger:=FItems[I].ProductId;
      Q.ParamByName('rq').AsFloat:=FItems[I].RequestedQty;
      Q.ParamByName('gq').AsFloat:=FItems[I].GivenQty;
      Q.ParamByName('ibu').AsInteger:=IfThen(FItems[I].IsBig,1,0);
      Q.ParamByName('pa').AsFloat:=FItems[I].PricePerUnit;
      Q.ParamByName('tp').AsFloat:=FItems[I].TotalPrice;
      Q.ExecSQL;

      var ItemId: Integer;
      Q.SQL.Text:='SELECT last_insert_rowid()'; Q.Open;
      ItemId:=Q.Fields[0].AsInteger; Q.Close;

      // FIFO: consume batches
      var NeedSmall:=FItems[I].GivenQty;
      var Batches:=TFDQuery.Create(nil);
      try
        Batches.Connection:=FDConn;
        Batches.SQL.Text:=
          'SELECT id,remaining_quantity,purchase_price_per_small FROM stock_in '+
          'WHERE product_id=:pid AND remaining_quantity>0 ORDER BY id';
        Batches.ParamByName('pid').AsInteger:=FItems[I].ProductId;
        Batches.Open;
        while not Batches.Eof and (NeedSmall>0) do
        begin
          var Avail:=Batches.FieldByName('remaining_quantity').AsFloat;
          var Use:=Min(Avail,NeedSmall);

          FDConn.ExecSQL(Format(
            'UPDATE stock_in SET remaining_quantity=remaining_quantity-%.6f WHERE id=%d',
            [Use, Batches.FieldByName('id').AsInteger]));

          Q.SQL.Text:='INSERT INTO stock_out_batch_usage (stock_out_item_id,stock_in_id,quantity) VALUES (:si,:bi,:q)';
          Q.ParamByName('si').AsInteger:=ItemId;
          Q.ParamByName('bi').AsInteger:=Batches.FieldByName('id').AsInteger;
          Q.ParamByName('q').AsFloat:=Use;
          Q.ExecSQL;

          NeedSmall:=NeedSmall-Use;
          Batches.Next;
        end;
      finally Batches.Free; end;

      // Update product quantity
      FDConn.ExecSQL(Format(
        'UPDATE products SET current_quantity=current_quantity-%.6f WHERE id=%d',
        [FItems[I].GivenQty, FItems[I].ProductId]));
    end;

    ShowMessage('Talabnoma saqlandi! № ' + DocNum);
    ExportToWord(HeaderId, DeptName, DocNum, ADate);

    // Reset
    FItemCount:=0; SetLength(FItems,0);
    pnlStage2.Visible:=False;
    pnlStage1.Visible:=True;
    edtDocNum.Text:='';
  except on E: Exception do
    ShowMessage('Xato: '+E.Message);
  end;
  Q.Free;
end;

procedure TfrmStockOut.ExportToWord(HeaderId: Integer; const DeptName, DocNum, ADate: string);
var
  Q: TFDQuery;
  SL: TStringList;
  FilePath, Row: string;
  Total: Double;
  N: Integer;
begin
  // Generate DOCX manually using XML (DOCX = ZIP with word/document.xml)
  // We use simple RTF as a universal alternative since Delphi has no built-in DOCX
  // Use SaveDialog to let user choose location
  var Dlg:=TSaveDialog.Create(nil);
  try
    Dlg.Title:='Talabnomani saqlash';
    Dlg.Filter:='Word fayl (*.rtf)|*.rtf';
    Dlg.FileName:='Talabnoma_'+DocNum+'.rtf';
    Dlg.DefaultExt:='rtf';
    if not Dlg.Execute then Exit;
    FilePath:=Dlg.FileName;
  finally Dlg.Free; end;

  SL:=TStringList.Create;
  Q:=TFDQuery.Create(nil);
  try
    // RTF Header
    SL.Add('{\rtf1\ansi\deff0{\fonttbl{\f0\froman\fcharset0 Times New Roman;}{\f1\fswiss\fcharset0 Arial;}}');
    SL.Add('{\colortbl;\red0\green0\blue0;\red63\green126\blue255;\red231\green76\blue60;}');
    SL.Add('\paperw12240\paperh15840\margl1440\margr1440\margt1440\margb1440');
    SL.Add('\f1\fs24');

    // Title
    SL.Add('\pard\qc\b\fs32 TALABNOMA \u8470 '+DocNum+'\b0\fs24\par');
    SL.Add('\par');
    SL.Add('\pard\ql Sana: '+ADate+'\par');
    SL.Add('Bo''lim: '+DeptName+'\par\par');

    // Table header
    SL.Add('\trowd\trgaph108');
    SL.Add('\cellx500\cellx3500\cellx5000\cellx6500\cellx8000\cellx9500\cellx11500\cellx13500');
    SL.Add('\b\pard\intbl \u8470 \cell Mahsulot \cell Birlik \cell Talab \cell Berildi \cell Narx \cell Jami (son) \cell Jami (yozuvda) \cell\b0\row');

    // Rows
    Q.Connection:=FDConn;
    Q.SQL.Text:=
      'SELECT i.*,p.name as pname, u1.name as bu, u2.name as su, '+
      '(SELECT s.conversion_rate FROM stock_in s JOIN stock_out_batch_usage bu ON s.id=bu.stock_in_id '+
      'WHERE bu.stock_out_item_id=i.id LIMIT 1) as conv_rate '+
      'FROM stock_out_items i '+
      'JOIN products p ON i.product_id=p.id '+
      'LEFT JOIN units u1 ON p.big_unit_id=u1.id '+
      'LEFT JOIN units u2 ON p.small_unit_id=u2.id '+
      'WHERE i.header_id=:hid';
    Q.ParamByName('hid').AsInteger:=HeaderId;
    Q.Open;

    N:=0; Total:=0;
    while not Q.Eof do
    begin
      Inc(N);
      var IsBig:=Q.FieldByName('is_big_unit').AsInteger=1;
      var Conv:=Q.FieldByName('conv_rate').AsFloat;
      if Conv=0 then Conv:=1;
      var UnitName:=IfThen(IsBig,Q.FieldByName('bu').AsString,Q.FieldByName('su').AsString);
      var ReqQ:=Q.FieldByName('requested_qty').AsFloat;
      var GivQ:=IfThen(IsBig,Q.FieldByName('given_qty').AsFloat/Conv,Q.FieldByName('given_qty').AsFloat);
      var TotP:=Q.FieldByName('total_price').AsFloat;
      var PriceU:=IfThen(GivQ>0,TotP/GivQ,0);

      Row:='\trowd\trgaph108\cellx500\cellx3500\cellx5000\cellx6500\cellx8000\cellx9500\cellx11500\cellx13500';
      SL.Add(Row);
      SL.Add(Format('\pard\intbl %d \cell %s \cell %s \cell %s \cell %s \cell %s \cell %s \cell %s \cell\row',
        [N,
         Q.FieldByName('pname').AsString,
         UnitName,
         FormatFloat('#,##0.##',ReqQ),
         FormatFloat('#,##0.##',GivQ),
         FormatFloat('#,##0',PriceU),
         FormatFloat('#,##0',TotP),
         AmountToTextUz(Round(TotP))
        ]));
      Total:=Total+TotP;
      Q.Next;
    end;

    // Total row
    SL.Add('\par');
    SL.Add(Format('\pard\qr\b JAMI SUMMA: %s (%s)\b0\par',
      [FormatFloat('#,##0',Total), AmountToTextUz(Round(Total))]));
    SL.Add('\par\par');
    SL.Add('\pard\ql Topshirdi: ______________________          Qabul qildi: ______________________\par');
    SL.Add('}');

    SL.SaveToFile(FilePath, TEncoding.UTF8);
    ShowMessage('Talabnoma saqlandi: '+FilePath);

    // Open the file
    ShellExecute(0,'open',PChar(FilePath),nil,nil,SW_SHOWNORMAL);

  finally
    SL.Free; Q.Free;
  end;
end;

end.
