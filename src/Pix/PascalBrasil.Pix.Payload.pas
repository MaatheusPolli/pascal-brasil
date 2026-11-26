unit PascalBrasil.Pix.Payload;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

{ Geração do payload PIX "copia e cola" (BR Code estático), conforme o
  Manual de Padrões para Iniciação do Pix / Manual do BR Code (Bacen). }

interface

type
  /// <summary>Dados do PIX estático. Record passado por valor (imutável para a lib).</summary>
  TPixOptions = record
    /// <summary>Chave PIX (CPF, CNPJ, e-mail, telefone +55... ou aleatória). Obrigatória.</summary>
    Chave: string;
    /// <summary>Nome do recebedor. Obrigatório; acentos removidos e truncado em 25.</summary>
    NomeRecebedor: string;
    /// <summary>Cidade do recebedor. Obrigatória; acentos removidos e truncada em 15.</summary>
    Cidade: string;
    /// <summary>Valor da transação; 0 = não informado (pagador digita).</summary>
    Valor: Currency;
    /// <summary>Identificador (até 25 caracteres A-Z a-z 0-9). Vazio = '***'.</summary>
    Txid: string;
    /// <summary>Mensagem opcional exibida ao pagador.</summary>
    Descricao: string;
  end;

  /// <summary>Gerador de BR Code PIX estático.</summary>
  TPix = class
  public
    /// <summary>Gera o payload "copia e cola", com CRC16 no final.</summary>
    /// <exception cref="EParametroInvalido">Campo obrigatório vazio, valor negativo,
    /// txid inválido ou conta do recebedor (ID 26) acima de 99 caracteres.</exception>
    class function GerarPayload(const AOptions: TPixOptions): string; static;
    /// <summary>True se o CRC final de APayload confere.</summary>
    class function ValidarCrc(const APayload: string): Boolean; static;
    /// <summary>Remove acentos e caracteres fora do ASCII imprimível.</summary>
    class function Normalizar(const AValue: string): string; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions, PascalBrasil.Pix.Tlv, PascalBrasil.Pix.Crc16;

const
  GUI_PIX = 'br.gov.bcb.pix';
  MAX_NOME = 25;
  MAX_CIDADE = 15;
  MAX_TXID = 25;

class function TPix.Normalizar(const AValue: string): string;
const
  // Equivalente ASCII dos caracteres Latin-1 U+00C0..U+00FF ('_' = descartar).
  // Mantido em ASCII para não depender da codificação do arquivo-fonte.
  LATIN1 = 'AAAAAA_CEEEEIIIIDNOOOOO_OUUUUY_saaaaaa_ceeeeiiiidnooooo_ouuuuy_y';
var
  U: UnicodeString;
  C: Char;
  I, LCode: Integer;
begin
  {$IFDEF FPC}
  U := UTF8Decode(AValue);
  {$ELSE}
  U := AValue;
  {$ENDIF}
  Result := '';
  for I := 1 to Length(U) do
  begin
    LCode := Ord(U[I]);
    if (LCode >= 32) and (LCode < 127) then
      Result := Result + Chr(LCode)
    else if (LCode >= $C0) and (LCode <= $FF) then
    begin
      C := LATIN1[LCode - $C0 + 1];
      if C <> '_' then
        Result := Result + C;
    end;
  end;
  Result := Trim(Result);
end;

function TxidValido(const ATxid: string): Boolean;
var
  I: Integer;
begin
  Result := (ATxid = '***') or ((Length(ATxid) >= 1) and (Length(ATxid) <= MAX_TXID));
  if Result and (ATxid <> '***') then
    for I := 1 to Length(ATxid) do
      if not CharInSet(ATxid[I], ['A'..'Z', 'a'..'z', '0'..'9']) then
        Exit(False);
end;

function FormatarValor(AValor: Currency): string;
var
  LFs: TFormatSettings;
begin
  LFs := {$IFDEF FPC}DefaultFormatSettings{$ELSE}TFormatSettings.Create{$ENDIF};
  LFs.DecimalSeparator := '.';
  LFs.ThousandSeparator := #0;
  Result := FormatFloat('0.00', AValor, LFs);
end;

class function TPix.GerarPayload(const AOptions: TPixOptions): string;
var
  LChave, LNome, LCidade, LTxid, LDescricao, LConta: string;
begin
  LChave := Trim(AOptions.Chave);
  LNome := Copy(Normalizar(AOptions.NomeRecebedor), 1, MAX_NOME);
  LCidade := Copy(Normalizar(AOptions.Cidade), 1, MAX_CIDADE);
  LDescricao := Normalizar(AOptions.Descricao);
  LTxid := Trim(AOptions.Txid);
  if LTxid = '' then
    LTxid := '***';

  if LChave = '' then
    raise EParametroInvalido.Create('Chave PIX é obrigatória');
  if LNome = '' then
    raise EParametroInvalido.Create('Nome do recebedor é obrigatório');
  if LCidade = '' then
    raise EParametroInvalido.Create('Cidade do recebedor é obrigatória');
  if AOptions.Valor < 0 then
    raise EParametroInvalido.Create('Valor não pode ser negativo');
  if not TxidValido(LTxid) then
    raise EParametroInvalido.CreateFmt('Txid inválido: "%s" (até 25 caracteres alfanuméricos)', [LTxid]);

  LConta := TTlv.Encode('00', GUI_PIX) + TTlv.Encode('01', LChave);
  if LDescricao <> '' then
    LConta := LConta + TTlv.Encode('02', LDescricao);

  Result :=
    TTlv.Encode('00', '01') +
    TTlv.Encode('26', LConta) +
    TTlv.Encode('52', '0000') +
    TTlv.Encode('53', '986');
  if AOptions.Valor > 0 then
    Result := Result + TTlv.Encode('54', FormatarValor(AOptions.Valor));
  Result := Result +
    TTlv.Encode('58', 'BR') +
    TTlv.Encode('59', LNome) +
    TTlv.Encode('60', LCidade) +
    TTlv.Encode('62', TTlv.Encode('05', LTxid)) +
    '6304';
  Result := Result + TCrc16.CalcularHex(Result);
end;

class function TPix.ValidarCrc(const APayload: string): Boolean;
var
  N: Integer;
begin
  N := Length(APayload);
  Result := (N > 8) and (Copy(APayload, N - 7, 4) = '6304')
    and SameText(Copy(APayload, N - 3, 4), TCrc16.CalcularHex(Copy(APayload, 1, N - 4)));
end;

end.
