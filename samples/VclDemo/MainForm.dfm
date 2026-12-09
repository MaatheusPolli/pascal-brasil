object FrmMain: TFrmMain
  Left = 0
  Top = 0
  BorderStyle = bsSingle
  Caption = 'PascalBrasil - VCL Demo'
  ClientHeight = 420
  ClientWidth = 520
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object LblDocumento: TLabel
    Left = 16
    Top = 16
    Width = 83
    Height = 15
    Caption = 'CPF ou CNPJ:'
  end
  object LblResultado: TLabel
    Left = 16
    Top = 68
    Width = 3
    Height = 15
  end
  object LblCep: TLabel
    Left = 16
    Top = 100
    Width = 24
    Height = 15
    Caption = 'CEP:'
  end
  object LblCepResultado: TLabel
    Left = 16
    Top = 143
    Width = 3
    Height = 15
  end
  object LblPixResultado: TLabel
    Left = 16
    Top = 274
    Width = 3
    Height = 15
  end
  object LblPixChave: TLabel
    Left = 16
    Top = 160
    Width = 60
    Height = 15
    Caption = 'Chave PIX:'
  end
  object LblPixNome: TLabel
    Left = 16
    Top = 190
    Width = 64
    Height = 15
    Caption = 'Recebedor:'
  end
  object LblPixCidade: TLabel
    Left = 16
    Top = 220
    Width = 40
    Height = 15
    Caption = 'Cidade:'
  end
  object LblPixValor: TLabel
    Left = 16
    Top = 250
    Width = 29
    Height = 15
    Caption = 'Valor:'
  end
  object EdtDocumento: TEdit
    Left = 16
    Top = 36
    Width = 300
    Height = 23
    TabOrder = 0
  end
  object BtnValidar: TButton
    Left = 324
    Top = 35
    Width = 180
    Height = 25
    Caption = 'Validar e formatar'
    TabOrder = 1
    OnClick = BtnValidarClick
  end
  object EdtCep: TEdit
    Left = 16
    Top = 120
    Width = 300
    Height = 23
    TabOrder = 2
  end
  object BtnConsultarCep: TButton
    Left = 324
    Top = 119
    Width = 180
    Height = 25
    Caption = 'Consultar CEP'
    TabOrder = 3
    OnClick = BtnConsultarCepClick
  end
  object EdtPixChave: TEdit
    Left = 100
    Top = 159
    Width = 404
    Height = 23
    TabOrder = 4
  end
  object EdtPixNome: TEdit
    Left = 100
    Top = 187
    Width = 404
    Height = 23
    TabOrder = 5
  end
  object EdtPixCidade: TEdit
    Left = 100
    Top = 217
    Width = 216
    Height = 23
    TabOrder = 6
  end
  object EdtPixValor: TEdit
    Left = 100
    Top = 247
    Width = 216
    Height = 23
    TabOrder = 7
    Text = '0'
  end
  object BtnGerarPix: TButton
    Left = 324
    Top = 246
    Width = 180
    Height = 25
    Caption = 'Gerar PIX copia e cola'
    TabOrder = 8
    OnClick = BtnGerarPixClick
  end
  object MemSaida: TMemo
    Left = 16
    Top = 291
    Width = 488
    Height = 113
    ReadOnly = True
    ScrollBars = ssVertical
    TabOrder = 9
  end
end
