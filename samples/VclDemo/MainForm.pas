unit MainForm;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls;

type
  TFrmMain = class(TForm)
    LblDocumento: TLabel;
    EdtDocumento: TEdit;
    BtnValidar: TButton;
    LblResultado: TLabel;
    LblCep: TLabel;
    EdtCep: TEdit;
    BtnConsultarCep: TButton;
    LblPixChave: TLabel;
    EdtPixChave: TEdit;
    LblPixNome: TLabel;
    EdtPixNome: TEdit;
    LblPixCidade: TLabel;
    EdtPixCidade: TEdit;
    LblPixValor: TLabel;
    EdtPixValor: TEdit;
    BtnGerarPix: TButton;
    MemSaida: TMemo;
    procedure BtnValidarClick(Sender: TObject);
    procedure BtnConsultarCepClick(Sender: TObject);
    procedure BtnGerarPixClick(Sender: TObject);
  end;

var
  FrmMain: TFrmMain;

implementation

{$R *.dfm}

uses
  PascalBrasil.Exceptions, PascalBrasil.Cpf, PascalBrasil.Cnpj, PascalBrasil.Mask,
  PascalBrasil.Pix.Payload, PascalBrasil.Cep;

procedure TFrmMain.BtnValidarClick(Sender: TObject);
var
  LDoc: string;
begin
  LDoc := TMask.Remove(EdtDocumento.Text);
  if Length(LDoc) = 11 then
  begin
    if TCpf.IsValid(LDoc) then
    begin
      EdtDocumento.Text := TCpf.Format(LDoc);
      LblResultado.Caption := 'CPF válido';
    end
    else
      LblResultado.Caption := 'CPF inválido';
  end
  else if Length(LDoc) = 14 then
  begin
    if TCnpj.IsValid(LDoc) then
    begin
      EdtDocumento.Text := TCnpj.Format(LDoc);
      LblResultado.Caption := 'CNPJ válido';
    end
    else
      LblResultado.Caption := 'CNPJ inválido';
  end
  else
    LblResultado.Caption := 'Informe 11 (CPF) ou 14 (CNPJ) caracteres';
end;

procedure TFrmMain.BtnConsultarCepClick(Sender: TObject);
var
  LClient: TCepClient;
  LEndereco: TEndereco;
begin
  LClient := TCepClient.Create;
  try
    try
      LEndereco := LClient.Consultar(EdtCep.Text);
      EdtCep.Text := TMask.Cep(LEndereco.Cep);
      MemSaida.Lines.Text := Format('%s, %s'#13#10'%s - %s/%s'#13#10'Fonte: %s',
        [LEndereco.Logradouro, LEndereco.Complemento, LEndereco.Bairro,
         LEndereco.Cidade, LEndereco.UF, LEndereco.Provider]);
    except
      on E: EPascalBrasil do
        MemSaida.Lines.Text := E.ClassName + ': ' + E.Message;
    end;
  finally
    LClient.Free;
  end;
end;

procedure TFrmMain.BtnGerarPixClick(Sender: TObject);
var
  LOpcoes: TPixOptions;
begin
  LOpcoes := Default(TPixOptions);
  LOpcoes.Chave := EdtPixChave.Text;
  LOpcoes.NomeRecebedor := EdtPixNome.Text;
  LOpcoes.Cidade := EdtPixCidade.Text;
  LOpcoes.Valor := StrToCurrDef(EdtPixValor.Text, 0);
  try
    MemSaida.Lines.Text := TPix.GerarPayload(LOpcoes);
  except
    on E: EPascalBrasil do
      MemSaida.Lines.Text := E.ClassName + ': ' + E.Message;
  end;
end;

end.
