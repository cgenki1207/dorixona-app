unit uDepartments;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, FireDAC.Comp.Client, uDatabase;

type
  TfrmDepartments = class(TFrame)
    procedure FrameCreate(Sender: TObject);
  private
    Grid: TStringGrid;
    edtName: TEdit;
    btnAdd: TButton;
    btnDelete: TButton;
    lblMsg: TLabel;
    procedure btnAddClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
  public
    procedure LoadData;
  end;

implementation

{$R *.dfm}

uses uMain;

procedure TfrmDepartments.FrameCreate(Sender: TObject);
var pnlTop, pnlForm, pnlList: TPanel; lblH, lbl: TLabel;
begin
  Color := $FFF5F7FA;

  pnlTop:=TPanel.Create(Self); pnlTop.Parent:=Self;
  pnlTop.Align:=alTop; pnlTop.Height:=60; pnlTop.Color:=clWhite; pnlTop.BevelOuter:=bvNone;
  lblH:=TLabel.Create(Self); lblH.Parent:=pnlTop;
  lblH.Caption:='Bo''limlar boshqaruvi'; lblH.Left:=20; lblH.Top:=18;
  lblH.Font.Size:=15; lblH.Font.Style:=[fsBold];

  pnlForm:=TPanel.Create(Self); pnlForm.Parent:=Self;
  pnlForm.Align:=alLeft; pnlForm.Width:=260; pnlForm.Color:=clWhite; pnlForm.BevelOuter:=bvNone;

  lbl:=TLabel.Create(Self); lbl.Parent:=pnlForm;
  lbl.Caption:='Bo''lim nomi'; lbl.Left:=12; lbl.Top:=20; lbl.Font.Size:=9;
  edtName:=TEdit.Create(Self); edtName.Parent:=pnlForm;
  edtName.Left:=12; edtName.Top:=38; edtName.Width:=230; edtName.Height:=28;

  btnAdd:=TButton.Create(Self); btnAdd.Parent:=pnlForm;
  btnAdd.Caption:='+ Qo''shish'; btnAdd.Left:=12; btnAdd.Top:=82;
  btnAdd.Width:=230; btnAdd.Height:=36; btnAdd.Font.Size:=10; btnAdd.Font.Style:=[fsBold];
  btnAdd.OnClick:=btnAddClick;

  btnDelete:=TButton.Create(Self); btnDelete.Parent:=pnlForm;
  btnDelete.Caption:='O''chirish'; btnDelete.Left:=12; btnDelete.Top:=132;
  btnDelete.Width:=230; btnDelete.Height:=32; btnDelete.Font.Color:=CLR_RED;
  btnDelete.OnClick:=btnDeleteClick;

  lblMsg:=TLabel.Create(Self); lblMsg.Parent:=pnlForm;
  lblMsg.Left:=12; lblMsg.Top:=178; lblMsg.Width:=230; lblMsg.WordWrap:=True;

  pnlList:=TPanel.Create(Self); pnlList.Parent:=Self;
  pnlList.Align:=alClient; pnlList.Color:=$FFF5F7FA; pnlList.BevelOuter:=bvNone;

  Grid:=TStringGrid.Create(Self); Grid.Parent:=pnlList;
  Grid.Left:=12; Grid.Top:=12; Grid.Width:=pnlList.Width-24; Grid.Height:=pnlList.Height-24;
  Grid.Anchors:=[akLeft,akTop,akRight,akBottom];
  Grid.FixedRows:=1; Grid.RowCount:=2; Grid.ColCount:=3;
  Grid.Options:=Grid.Options+[goRowSelect]-[goEditing];
  Grid.RowHeights[0]:=30;
  Grid.Cells[0,0]:='№'; Grid.ColWidths[0]:=40;
  Grid.Cells[1,0]:='Bo''lim nomi'; Grid.ColWidths[1]:=300;
  Grid.Cells[2,0]:='Yozilgan talabnomalar'; Grid.ColWidths[2]:=200;
end;

procedure TfrmDepartments.LoadData;
var Q: TFDQuery; Row: Integer;
begin
  Row:=1; Grid.RowCount:=2;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:=
      'SELECT d.id, d.name, COUNT(h.id) as cnt FROM departments d '+
      'LEFT JOIN stock_out_header h ON h.department_id=d.id '+
      'GROUP BY d.id ORDER BY d.name';
    Q.Open;
    while not Q.Eof do
    begin
      if Row>=Grid.RowCount then Grid.RowCount:=Row+1;
      Grid.RowHeights[Row]:=26;
      Grid.Cells[0,Row]:=IntToStr(Row);
      Grid.Cells[1,Row]:=Q.FieldByName('name').AsString;
      Grid.Cells[2,Row]:=IntToStr(Q.FieldByName('cnt').AsInteger)+' ta';
      Grid.Objects[0,Row]:=TObject(Q.FieldByName('id').AsInteger);
      Inc(Row); Q.Next;
    end;
  finally Q.Free; end;
end;

procedure TfrmDepartments.btnAddClick(Sender: TObject);
var Q: TFDQuery;
begin
  if Trim(edtName.Text)='' then begin lblMsg.Caption:='Nomni kiriting!'; Exit; end;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:='INSERT INTO departments (name) VALUES (:n)';
    Q.ParamByName('n').AsString:=Trim(edtName.Text);
    try
      Q.ExecSQL;
      edtName.Text:=''; lblMsg.Caption:='Qo''shildi!'; lblMsg.Font.Color:=CLR_GREEN;
      LoadData;
    except on E: Exception do
    begin lblMsg.Caption:='Xato: '+E.Message; lblMsg.Font.Color:=CLR_RED; end;
    end;
  finally Q.Free; end;
end;

procedure TfrmDepartments.btnDeleteClick(Sender: TObject);
var Id: Integer; Q: TFDQuery;
begin
  if Grid.Row<1 then Exit;
  Id:=Integer(Grid.Objects[0,Grid.Row]);
  if Id=0 then Exit;
  if MessageDlg('Bu bo''limni o''chirmoqchimisiz?',mtConfirmation,[mbYes,mbNo],0)<>mrYes then Exit;
  Q:=TFDQuery.Create(nil);
  try
    Q.Connection:=FDConn;
    Q.SQL.Text:='DELETE FROM departments WHERE id=:id';
    Q.ParamByName('id').AsInteger:=Id;
    try
      Q.ExecSQL; lblMsg.Caption:='O''chirildi.'; lblMsg.Font.Color:=CLR_GREEN; LoadData;
    except on E: Exception do
    begin lblMsg.Caption:='O''chirib bo''lmadi (bog''liq talabnomalar bor).'; lblMsg.Font.Color:=CLR_RED; end;
    end;
  finally Q.Free; end;
end;

end.
