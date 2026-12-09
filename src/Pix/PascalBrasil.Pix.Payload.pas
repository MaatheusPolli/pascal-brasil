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
    /// <summary>Le um BR Code PIX estatico e valida CRC e campos obrigatorios.</summary>
    /// <exception cref="EParametroInvalido">Payload invalido ou nao suportado.</exception>
    class function LerPayload(const APayload: string): TPixOptions; static;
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
  MAX_VALOR = 13;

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
  if (Length(Result) > MAX_VALOR) or (Result = '0.00') then
    raise EParametroInvalido.Create('Valor PIX fora do intervalo representavel');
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

function DecodificarCampos(const ADados: string): TTlvItems;
var
  LEncontrados: array[0..99] of Boolean;
  LItem: TTlvItem;
  LId: Integer;
begin
  Result := TTlv.Decode(ADados);
  FillChar(LEncontrados, SizeOf(LEncontrados), 0);
  for LItem in Result do
  begin
    LId := StrToInt(LItem.Id);
    if LEncontrados[LId] then
      raise EParametroInvalido.CreateFmt('Campo PIX duplicado: %s', [LItem.Id]);
    if LItem.Valor = '' then
      raise EParametroInvalido.CreateFmt('Campo PIX vazio: %s', [LItem.Id]);
    LEncontrados[LId] := True;
  end;
end;

function CampoPix(const AItens: TTlvItems; const AId: string;
  AObrigatorio: Boolean = True): string;
begin
  Result := TTlv.Find(AItens, AId);
  if AObrigatorio and (Result = '') then
    raise EParametroInvalido.CreateFmt('Campo PIX obrigatorio ausente: %s', [AId]);
end;

class function TPix.LerPayload(const APayload: string): TPixOptions;
var
  LItens, LConta, LAdicional: TTlvItems;
  LMetodo, LValor: string;
  LFmt: TFormatSettings;
  I, LPonto: Integer;
begin
  if not ValidarCrc(APayload) then
    raise EParametroInvalido.Create('CRC PIX invalido');
  LItens := DecodificarCampos(APayload);
  if LItens[0].Id <> '00' then
    raise EParametroInvalido.Create('Indicador de formato PIX fora do primeiro campo');
  if LItens[High(LItens)].Id <> '63' then
    raise EParametroInvalido.Create('CRC PIX fora do campo final');
  LMetodo := CampoPix(LItens, '01', False);
  if (CampoPix(LItens, '00') <> '01') or
     ((LMetodo <> '') and (LMetodo <> '11')) or
     (Length(CampoPix(LItens, '52')) <> 4) or
     (CampoPix(LItens, '53') <> '986') or (CampoPix(LItens, '58') <> 'BR') then
    raise EParametroInvalido.Create('BR Code PIX estatico em BRL esperado');

  LConta := DecodificarCampos(CampoPix(LItens, '26'));
  if (CampoPix(LConta, '25', False) <> '') or (CampoPix(LConta, '03', False) <> '') then
    raise EParametroInvalido.Create('Somente PIX estatico por chave e suportado');
  if not SameText(CampoPix(LConta, '00'), GUI_PIX) then
    raise EParametroInvalido.Create('Identificador PIX invalido');
  Result.Chave := CampoPix(LConta, '01');
  Result.Descricao := CampoPix(LConta, '02', False);
  Result.NomeRecebedor := CampoPix(LItens, '59');
  Result.Cidade := CampoPix(LItens, '60');
  LAdicional := DecodificarCampos(CampoPix(LItens, '62'));
  Result.Txid := CampoPix(LAdicional, '05');
  if (Trim(Result.Chave) = '') or (Trim(Result.NomeRecebedor) = '') or
     (Trim(Result.Cidade) = '') or (Length(Result.NomeRecebedor) > MAX_NOME) or
     (Length(Result.Cidade) > MAX_CIDADE) or not TxidValido(Result.Txid) then
    raise EParametroInvalido.Create('Campos do recebedor ou Txid invalidos');

  Result.Valor := 0;
  LValor := CampoPix(LItens, '54', False);
  if LValor <> '' then
  begin
    LPonto := Pos('.', LValor);
    if (Length(LValor) > MAX_VALOR) or ((LPonto > 0) and
       ((LPonto = 1) or (Length(LValor) - LPonto > 2))) then
      raise EParametroInvalido.Create('Valor PIX invalido');
    for I := 1 to Length(LValor) do
      if (I <> LPonto) and not CharInSet(LValor[I], ['0'..'9']) then
        raise EParametroInvalido.Create('Valor PIX invalido');
    LFmt := {$IFDEF FPC}DefaultFormatSettings{$ELSE}TFormatSettings.Create{$ENDIF};
    LFmt.DecimalSeparator := '.';
    LFmt.ThousandSeparator := #0;
    if LPonto = Length(LValor) then
      SetLength(LValor, LPonto - 1);
    if not TryStrToCurr(LValor, Result.Valor, LFmt) or (Result.Valor <= 0) then
      raise EParametroInvalido.Create('Valor PIX invalido');
  end;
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
