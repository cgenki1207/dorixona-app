unit uMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.StdCtrls,
  uDatabase;

type
  TNavItem = (nvDashboard, nvProducts, nvStockIn, nvStockOut, nvDepartments, nvReports, nvUnits);

  TfrmMain = class(TForm)
    pnlSidebar: TPanel;
    pnlContent: TPanel;
    pnlLogo: TPanel;
    lblLogo: TLabel;
    lblLogoSub: TLabel;
    pnlNav: TPanel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
  private
    FNavButtons: array[TNavItem] of TPanel;
    FCurrentView: TNavItem;
    procedure BuildSidebar;
    procedure CreateNavButton(Item: TNavItem; const ACaption, AIcon: string; ATop: Integer);
    procedure NavClick(Sender: TObject);
    procedure SetActiveNav(Item: TNavItem);
    procedure ShowView(Item: TNavItem);
  public
    procedure RefreshCurrentView;
  end;

var
  frmMain: TfrmMain;

const
  CLR_SIDEBAR   = $FF1E222A;
  CLR_ACTIVE    = $FF3D7EFF;
  CLR_HOVER     = $FF2A2F3A;
  CLR_TEXT      = $FFECF0F1;
  CLR_SUBTEXT   = $FF8E9BAE;
  CLR_BG        = $FFF5F7FA;
  CLR_SURFACE   = $FFFFFFFF;
  CLR_PRIMARY   = $FF3D7EFF;
  CLR_RED       = $FFE74C3C;
  CLR_GREEN     = $FF2ECC71;

implementation

{$R *.dfm}

uses
  uDashboard, uProducts, uStockIn, uStockOut, uDepartments, uReports, uUnits;

var
  Frames: array[TNavItem] of TFrame;

procedure TfrmMain.FormCreate(Sender: TObject);
begin
  Caption := 'Dorixona Buxgalteriya';
  Color := CLR_BG;
  Width := 1280;
  Height := 800;
  WindowState := wsMaximized;
  Position := poScreenCenter;

  InitDatabase;
  BuildSidebar;

  // Create all frames
  Frames[nvDashboard]   := TfrmDashboard.Create(Self);
  Frames[nvProducts]    := TfrmProducts.Create(Self);
  Frames[nvStockIn]     := TfrmStockIn.Create(Self);
  Frames[nvStockOut]    := TfrmStockOut.Create(Self);
  Frames[nvDepartments] := TfrmDepartments.Create(Self);
  Frames[nvReports]     := TfrmReports.Create(Self);
  Frames[nvUnits]       := TfrmUnits.Create(Self);

  for var V := Low(TNavItem) to High(TNavItem) do
  begin
    Frames[V].Parent := pnlContent;
    Frames[V].Align := alClient;
    Frames[V].Visible := False;
  end;

  ShowView(nvDashboard);
end;

procedure TfrmMain.FormDestroy(Sender: TObject);
begin
  if Assigned(FDConn) then FDConn.Free;
end;

procedure TfrmMain.FormResize(Sender: TObject);
begin
  pnlSidebar.Width := Max(180, Width div 7);
end;

procedure TfrmMain.BuildSidebar;
begin
  pnlSidebar.Color := CLR_SIDEBAR;
  pnlSidebar.Align := alLeft;
  pnlSidebar.Width := 210;
  pnlSidebar.BevelOuter := bvNone;

  pnlLogo.Parent := pnlSidebar;
  pnlLogo.Align := alTop;
  pnlLogo.Height := 70;
  pnlLogo.Color := CLR_SIDEBAR;
  pnlLogo.BevelOuter := bvNone;

  lblLogo.Caption := '⊕  DORIXONA';
  lblLogo.Font.Color := clWhite;
  lblLogo.Font.Size := 14;
  lblLogo.Font.Style := [fsBold];
  lblLogo.Parent := pnlLogo;
  lblLogo.Left := 18;
  lblLogo.Top := 18;

  lblLogoSub.Caption := 'Buxgalteriya Tizimi';
  lblLogoSub.Font.Color := CLR_SUBTEXT;
  lblLogoSub.Font.Size := 8;
  lblLogoSub.Parent := pnlLogo;
  lblLogoSub.Left := 18;
  lblLogoSub.Top := 42;

  pnlNav.Parent := pnlSidebar;
  pnlNav.Align := alClient;
  pnlNav.Color := CLR_SIDEBAR;
  pnlNav.BevelOuter := bvNone;

  CreateNavButton(nvDashboard,   '  Bosh sahifa',           '⌂', 10);
  CreateNavButton(nvProducts,    '  Mahsulotlar',           '▣', 60);
  CreateNavButton(nvStockIn,     '  Kirim (Stock In)',       '↑', 110);
  CreateNavButton(nvStockOut,    '  Chiqim (Talabnoma)',     '↓', 160);
  CreateNavButton(nvDepartments, '  Bo''limlar',             '▦', 210);
  CreateNavButton(nvReports,     '  Hisobotlar',             '≡', 260);
  CreateNavButton(nvUnits,       '  O''lchov birliklari',    '▪', 310);
end;

procedure TfrmMain.CreateNavButton(Item: TNavItem; const ACaption, AIcon: string; ATop: Integer);
var
  Pnl: TPanel;
  Lbl: TLabel;
begin
  Pnl := TPanel.Create(Self);
  Pnl.Parent := pnlNav;
  Pnl.Left := 0;
  Pnl.Top := ATop;
  Pnl.Width := pnlNav.Width;
  Pnl.Height := 44;
  Pnl.Anchors := [akLeft, akTop, akRight];
  Pnl.BevelOuter := bvNone;
  Pnl.Color := CLR_SIDEBAR;
  Pnl.Cursor := crHandPoint;
  Pnl.Tag := Ord(Item);
  Pnl.OnClick := NavClick;

  Lbl := TLabel.Create(Self);
  Lbl.Parent := Pnl;
  Lbl.Caption := ACaption;
  Lbl.Left := 16;
  Lbl.Top := 13;
  Lbl.Font.Color := CLR_SUBTEXT;
  Lbl.Font.Size := 10;
  Lbl.Tag := Ord(Item);
  Lbl.OnClick := NavClick;
  Lbl.Cursor := crHandPoint;

  FNavButtons[Item] := Pnl;
end;

procedure TfrmMain.NavClick(Sender: TObject);
var Tag: Integer;
begin
  if Sender is TPanel then Tag := (Sender as TPanel).Tag
  else if Sender is TLabel then Tag := (Sender as TLabel).Tag
  else Exit;

  ShowView(TNavItem(Tag));
end;

procedure TfrmMain.SetActiveNav(Item: TNavItem);
var V: TNavItem;
begin
  for V := Low(TNavItem) to High(TNavItem) do
  begin
    if Assigned(FNavButtons[V]) then
    begin
      if V = Item then
      begin
        FNavButtons[V].Color := CLR_ACTIVE;
        TLabel(FNavButtons[V].Controls[0]).Font.Color := clWhite;
        TLabel(FNavButtons[V].Controls[0]).Font.Style := [fsBold];
      end
      else
      begin
        FNavButtons[V].Color := CLR_SIDEBAR;
        TLabel(FNavButtons[V].Controls[0]).Font.Color := CLR_SUBTEXT;
        TLabel(FNavButtons[V].Controls[0]).Font.Style := [];
      end;
    end;
  end;
end;

procedure TfrmMain.ShowView(Item: TNavItem);
begin
  FCurrentView := Item;
  SetActiveNav(Item);

  for var V := Low(TNavItem) to High(TNavItem) do
    if Assigned(Frames[V]) then
      Frames[V].Visible := (V = Item);

  if Assigned(Frames[Item]) then
    (Frames[Item] as TFrame).BringToFront;

  RefreshCurrentView;
end;

procedure TfrmMain.RefreshCurrentView;
begin
  case FCurrentView of
    nvDashboard:   (Frames[nvDashboard]   as TfrmDashboard).LoadData;
    nvProducts:    (Frames[nvProducts]    as TfrmProducts).LoadData;
    nvStockIn:     (Frames[nvStockIn]     as TfrmStockIn).LoadData;
    nvStockOut:    (Frames[nvStockOut]    as TfrmStockOut).LoadData;
    nvDepartments: (Frames[nvDepartments] as TfrmDepartments).LoadData;
    nvReports:     (Frames[nvReports]     as TfrmReports).LoadData;
    nvUnits:       (Frames[nvUnits]       as TfrmUnits).LoadData;
  end;
end;

end.
