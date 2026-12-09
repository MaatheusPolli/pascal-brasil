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
    LblCepResultado: TLabel;
    LblPixResultado: TLabel;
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
  private
    procedure ConsultaCepTerminou(Sender: TObject);
  public
    function CloseQuery: Boolean; override;
  end;

var
  FrmMain: TFrmMain;

implementation

{$R *.dfm}

uses
  PascalBrasil.Exceptions, PascalBrasil.Cpf, PascalBrasil.Cnpj, PascalBrasil.Mask,
  PascalBrasil.Pix.Payload, PascalBrasil.Cep, PascalBrasil.Http;

type
  TConsultaCepThread = class(TThread)
  private
    FCep: string;
    FEndereco: TEndereco;
  protected
    procedure Execute; override;
  public
    constructor Create(const ACep: string);
  end;

constructor TConsultaCepThread.Create(const ACep: string);
begin
  inherited Create(True);
  FCep := ACep;
  FreeOnTerminate := True;
end;

procedure TConsultaCepThread.Execute;
var
  LClient: TCepClient;
  LConfig: TConsultaConfig;
begin
  LClient := TCepClient.Create;
  try
    LConfig := TConsultaConfig.Padrao;
    LConfig.Tentativas := 1;
    LConfig.TimeoutMs := 3000;
    LClient.Config := LConfig;
    FEndereco := LClient.Consultar(FCep);
  finally
    LClient.Free;
  end;
end;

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

function TFrmMain.CloseQuery: Boolean;
begin
  Result := BtnConsultarCep.Enabled and inherited CloseQuery;
end;

procedure TFrmMain.BtnConsultarCepClick(Sender: TObject);
var
  LThread: TConsultaCepThread;
begin
  LThread := TConsultaCepThread.Create(EdtCep.Text);
  LThread.OnTerminate := ConsultaCepTerminou;
  BtnConsultarCep.Enabled := False;
  EdtCep.Enabled := False;
  LblCepResultado.Caption := 'Consultando CEP...';
  LThread.Start;
end;

procedure TFrmMain.ConsultaCepTerminou(Sender: TObject);
var
  LThread: TConsultaCepThread;
  LEndereco: TEndereco;
begin
  BtnConsultarCep.Enabled := True;
  EdtCep.Enabled := True;
  LThread := TConsultaCepThread(Sender);
  if Assigned(LThread.FatalException) then
  begin
    if LThread.FatalException is EPascalBrasil then
      LblCepResultado.Caption := EPascalBrasil(LThread.FatalException).Message
    else
      LblCepResultado.Caption := 'Falha ao consultar CEP';
    Exit;
  end;
  LEndereco := LThread.FEndereco;
  LblCepResultado.Caption := 'CEP encontrado';
  EdtCep.Text := TMask.Cep(LEndereco.Cep);
  MemSaida.Lines.Text := Format('%s, %s'#13#10'%s - %s/%s'#13#10'Fonte: %s',
    [LEndereco.Logradouro, LEndereco.Complemento, LEndereco.Bairro,
     LEndereco.Cidade, LEndereco.UF, LEndereco.Provider]);
end;

procedure TFrmMain.BtnGerarPixClick(Sender: TObject);
var
  LOpcoes: TPixOptions;
begin
  LOpcoes := Default(TPixOptions);
  LOpcoes.Chave := EdtPixChave.Text;
  LOpcoes.NomeRecebedor := EdtPixNome.Text;
  LOpcoes.Cidade := EdtPixCidade.Text;
  LblPixResultado.Caption := '';
  if (Trim(EdtPixValor.Text) <> '') and not TryStrToCurr(EdtPixValor.Text, LOpcoes.Valor) then
  begin
    LblPixResultado.Caption := 'Informe um valor numérico válido';
    EdtPixValor.SetFocus;
    Exit;
  end;
  try
    MemSaida.Lines.Text := TPix.GerarPayload(LOpcoes);
  except
    on E: EPascalBrasil do
      LblPixResultado.Caption := E.Message;
  end;
end;

end.
