program PharmacyApp;

uses
  Vcl.Forms,
  uMain in 'uMain.pas' {frmMain},
  uDatabase in 'uDatabase.pas',
  uNumberToWords in 'uNumberToWords.pas',
  uDashboard in 'uDashboard.pas' {frmDashboard: TFrame},
  uProducts in 'uProducts.pas' {frmProducts: TFrame},
  uStockIn in 'uStockIn.pas' {frmStockIn: TFrame},
  uStockOut in 'uStockOut.pas' {frmStockOut: TFrame},
  uDepartments in 'uDepartments.pas' {frmDepartments: TFrame},
  uReports in 'uReports.pas' {frmReports: TFrame},
  uUnits in 'uUnits.pas' {frmUnits: TFrame};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Dorixona Buxgalteriya';
  Application.CreateForm(TfrmMain, frmMain);
  Application.Run;
end.
