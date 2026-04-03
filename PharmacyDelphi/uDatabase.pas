unit uDatabase;

interface

uses
  System.SysUtils, System.Classes, Data.DB,
  FireDAC.Comp.Client, FireDAC.Stan.Def, FireDAC.Stan.ASync,
  FireDAC.Phys.SQLite, FireDAC.Phys.SQLiteDef, FireDAC.Stan.ExprFuncs,
  FireDAC.UI.Intf, FireDAC.VCLUI.Wait;

var
  FDConn: TFDConnection;
  DBPath: string;

procedure InitDatabase;
procedure ExecSQL(const ASQL: string);
function  QueryValue(const ASQL: string): Variant;

implementation

uses
  System.IOUtils, Vcl.Forms;

procedure InitDatabase;
var
  Q: TFDQuery;
begin
  DBPath := TPath.Combine(ExtractFilePath(Application.ExeName), 'pharmacy.db');

  FDConn := TFDConnection.Create(nil);
  FDConn.DriverName := 'SQLite';
  FDConn.Params.Values['Database'] := DBPath;
  FDConn.Params.Values['ForeignKeys'] := 'True';
  FDConn.LoginPrompt := False;
  FDConn.Connected := True;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;

    // Units
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS units (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  name TEXT NOT NULL UNIQUE' +
      ')';
    Q.ExecSQL;

    // Departments
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS departments (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  name TEXT NOT NULL UNIQUE' +
      ')';
    Q.ExecSQL;

    // Products
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS products (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  name TEXT NOT NULL UNIQUE,' +
      '  big_unit_id INTEGER,' +
      '  small_unit_id INTEGER,' +
      '  current_quantity REAL DEFAULT 0.0,' +
      '  FOREIGN KEY (big_unit_id) REFERENCES units(id),' +
      '  FOREIGN KEY (small_unit_id) REFERENCES units(id)' +
      ')';
    Q.ExecSQL;

    // Stock In
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS stock_in (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  product_id INTEGER NOT NULL,' +
      '  quantity REAL NOT NULL,' +
      '  purchase_price_per_small REAL NOT NULL,' +
      '  remaining_quantity REAL NOT NULL,' +
      '  conversion_rate REAL NOT NULL DEFAULT 1.0,' +
      '  is_big_unit INTEGER DEFAULT 1,' +
      '  entered_quantity REAL,' +
      '  entered_price REAL,' +
      '  expiration_date TEXT,' +
      '  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,' +
      '  FOREIGN KEY (product_id) REFERENCES products(id)' +
      ')';
    Q.ExecSQL;

    // Stock Out Header
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS stock_out_header (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  department_id INTEGER NOT NULL,' +
      '  doc_number TEXT NOT NULL,' +
      '  date TEXT NOT NULL,' +
      '  total_amount REAL DEFAULT 0.0,' +
      '  FOREIGN KEY (department_id) REFERENCES departments(id)' +
      ')';
    Q.ExecSQL;

    // Stock Out Items
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS stock_out_items (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  header_id INTEGER NOT NULL,' +
      '  product_id INTEGER NOT NULL,' +
      '  requested_qty REAL NOT NULL,' +
      '  given_qty REAL NOT NULL,' +
      '  is_big_unit INTEGER DEFAULT 0,' +
      '  price_at_sale REAL NOT NULL,' +
      '  total_price REAL NOT NULL,' +
      '  FOREIGN KEY (header_id) REFERENCES stock_out_header(id),' +
      '  FOREIGN KEY (product_id) REFERENCES products(id)' +
      ')';
    Q.ExecSQL;

    // Batch usage
    Q.SQL.Text :=
      'CREATE TABLE IF NOT EXISTS stock_out_batch_usage (' +
      '  id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      '  stock_out_item_id INTEGER NOT NULL,' +
      '  stock_in_id INTEGER NOT NULL,' +
      '  quantity REAL NOT NULL,' +
      '  FOREIGN KEY (stock_out_item_id) REFERENCES stock_out_items(id),' +
      '  FOREIGN KEY (stock_in_id) REFERENCES stock_in(id)' +
      ')';
    Q.ExecSQL;

    // Seed units if empty
    Q.SQL.Text := 'SELECT COUNT(*) FROM units';
    Q.Open;
    if Q.Fields[0].AsInteger = 0 then
    begin
      Q.Close;
      Q.SQL.Text := 'INSERT INTO units (name) VALUES (:n)';
      Q.ParamByName('n').AsString := 'Upakovka'; Q.ExecSQL;
      Q.ParamByName('n').AsString := 'Dona';     Q.ExecSQL;
      Q.ParamByName('n').AsString := 'Kg';       Q.ExecSQL;
      Q.ParamByName('n').AsString := 'Litr';     Q.ExecSQL;
      Q.ParamByName('n').AsString := 'Ml';       Q.ExecSQL;
    end else
      Q.Close;

    // Seed departments if empty
    Q.SQL.Text := 'SELECT COUNT(*) FROM departments';
    Q.Open;
    if Q.Fields[0].AsInteger = 0 then
    begin
      Q.Close;
      Q.SQL.Text := 'INSERT INTO departments (name) VALUES (:n)';
      Q.ParamByName('n').AsString := 'Ambulatoriya'; Q.ExecSQL;
      Q.ParamByName('n').AsString := 'Statsionar';   Q.ExecSQL;
      Q.ParamByName('n').AsString := 'Ombor';        Q.ExecSQL;
    end else
      Q.Close;

    FDConn.Commit;
  finally
    Q.Free;
  end;
end;

procedure ExecSQL(const ASQL: string);
var Q: TFDQuery;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text := ASQL;
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

function QueryValue(const ASQL: string): Variant;
var Q: TFDQuery;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FDConn;
    Q.SQL.Text := ASQL;
    Q.Open;
    if not Q.IsEmpty then
      Result := Q.Fields[0].Value
    else
      Result := Null;
  finally
    Q.Free;
  end;
end;

end.
