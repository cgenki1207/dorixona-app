object frmMain: TfrmMain
  Left = 0
  Top = 0
  Caption = 'Dorixona Buxgalteriya'
  ClientHeight = 800
  ClientWidth = 1280
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnResize = FormResize
  PixelsPerInch = 96
  TextHeight = 16
  object pnlSidebar: TPanel
    Left = 0
    Top = 0
    Width = 210
    Height = 800
    Align = alLeft
    BevelOuter = bvNone
    TabOrder = 0
    object pnlLogo: TPanel
      Left = 0
      Top = 0
      Width = 210
      Height = 70
      Align = alTop
      BevelOuter = bvNone
      TabOrder = 0
      object lblLogo: TLabel
        Left = 18
        Top = 18
        Width = 80
        Height = 20
        Caption = 'DORIXONA'
      end
      object lblLogoSub: TLabel
        Left = 18
        Top = 42
        Width = 120
        Height = 14
        Caption = 'Buxgalteriya Tizimi'
      end
    end
    object pnlNav: TPanel
      Left = 0
      Top = 70
      Width = 210
      Height = 730
      Align = alClient
      BevelOuter = bvNone
      TabOrder = 1
    end
  end
  object pnlContent: TPanel
    Left = 210
    Top = 0
    Width = 1070
    Height = 800
    Align = alClient
    BevelOuter = bvNone
    Color = clBtnFace
    TabOrder = 1
  end
end
