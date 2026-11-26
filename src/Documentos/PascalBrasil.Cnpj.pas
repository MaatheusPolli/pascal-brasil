unit PascalBrasil.Cnpj;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Validação, formatação e geração de CNPJ, numérico e alfanumérico.</summary>
  /// <remarks>
  /// CNPJ alfanumérico (IN RFB nº 2.229/2024, a partir de jul/2026): as 12
  /// primeiras posições aceitam 0-9 e A-Z; os 2 dígitos verificadores continuam
  /// numéricos. Cada caractere vale Ord(c) - 48 no módulo 11 (pesos 2..9), o que
  /// mantém o cálculo idêntico ao CNPJ numérico.
  /// </remarks>
  TCnpj = record
  public
    /// <summary>True se AValue é um CNPJ válido (numérico ou alfanumérico), com ou sem máscara.</summary>
    class function IsValid(const AValue: string): Boolean; static;
    /// <summary>Levanta EDocumentoInvalido se AValue não for um CNPJ válido.</summary>
    class procedure Validate(const AValue: string); static;
    /// <summary>Aplica a máscara 00.000.000/0000-00 (letras preservadas, em maiúsculas).</summary>
    /// <exception cref="EDocumentoInvalido">Se não houver exatamente 14 caracteres.</exception>
    class function Format(const AValue: string): string; static;
    /// <summary>Remove a máscara (. / - e espaços) e converte para maiúsculas.</summary>
    class function Unformat(const AValue: string): string; static;
    /// <summary>Gera um CNPJ válido aleatório (matriz, 0001).</summary>
    /// <param name="AAlfanumerico">Se True, a raiz pode conter letras.</param>
    class function Generate(AFormatado: Boolean = False; AAlfanumerico: Boolean = False): string; static;
    /// <summary>Calcula os 2 dígitos verificadores para os 12 caracteres-base.</summary>
    class function CalcularDV(const ABase: string): string; static;
    /// <summary>True se o CNPJ (sem máscara) contém letras.</summary>
    class function IsAlfanumerico(const AValue: string): Boolean; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions, PascalBrasil.Modulo11;

const
  TAMANHO = 14;
  CICLO_PESOS = 9;
  ALFANUM = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

function BaseValida(const ABase: string): Boolean;
var
  I: Integer;
begin
  Result := Length(ABase) = TAMANHO - 2;
  if Result then
    for I := 1 to Length(ABase) do
      if not CharInSet(ABase[I], ['0'..'9', 'A'..'Z']) then
        Exit(False);
end;

class function TCnpj.CalcularDV(const ABase: string): string;
var
  LValores: TDigitos;
  LDv1, LDv2: Integer;
begin
  if not BaseValida(ABase) then
    raise EDocumentoInvalido.CreateFmt('Base de CNPJ inválida: "%s"', [ABase]);
  LValores := TModulo11.DeString(ABase);
  LDv1 := TModulo11.Digito(LValores, CICLO_PESOS);
  SetLength(LValores, Length(LValores) + 1);
  LValores[High(LValores)] := LDv1;
  LDv2 := TModulo11.Digito(LValores, CICLO_PESOS);
  Result := IntToStr(LDv1) + IntToStr(LDv2);
end;

class function TCnpj.Unformat(const AValue: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(AValue) do
    if not CharInSet(AValue[I], ['.', '/', '-', ' ']) then
      Result := Result + AValue[I];
  Result := UpperCase(Result);
end;

class function TCnpj.IsAlfanumerico(const AValue: string): Boolean;
var
  I: Integer;
begin
  for I := 1 to Length(AValue) do
    if CharInSet(AValue[I], ['A'..'Z', 'a'..'z']) then
      Exit(True);
  Result := False;
end;

class function TCnpj.IsValid(const AValue: string): Boolean;
var
  LCnpj, LDv: string;
begin
  LCnpj := Unformat(AValue);
  if Length(LCnpj) <> TAMANHO then
    Exit(False);
  LDv := Copy(LCnpj, 13, 2);
  if not (CharInSet(LDv[1], ['0'..'9']) and CharInSet(LDv[2], ['0'..'9'])) then
    Exit(False);
  if LCnpj = StringOfChar(LCnpj[1], TAMANHO) then
    Exit(False);
  Result := BaseValida(Copy(LCnpj, 1, 12)) and (LDv = CalcularDV(Copy(LCnpj, 1, 12)));
end;

class procedure TCnpj.Validate(const AValue: string);
begin
  if not IsValid(AValue) then
    raise EDocumentoInvalido.CreateFmt('CNPJ inválido: "%s"', [AValue]);
end;

class function TCnpj.Format(const AValue: string): string;
var
  C: string;
begin
  C := Unformat(AValue);
  if Length(C) <> TAMANHO then
    raise EDocumentoInvalido.CreateFmt('CNPJ deve ter 14 caracteres: "%s"', [AValue]);
  Result := Copy(C, 1, 2) + '.' + Copy(C, 3, 3) + '.' + Copy(C, 6, 3) + '/' +
    Copy(C, 9, 4) + '-' + Copy(C, 13, 2);
end;

class function TCnpj.Generate(AFormatado, AAlfanumerico: Boolean): string;
var
  I, LFaixa: Integer;
begin
  if AAlfanumerico then
    LFaixa := Length(ALFANUM)
  else
    LFaixa := 10;
  repeat
    Result := '';
    for I := 1 to 8 do
      Result := Result + ALFANUM[1 + Random(LFaixa)];
  until Result <> StringOfChar(Result[1], 8);
  Result := Result + '0001';
  Result := Result + CalcularDV(Result);
  if AFormatado then
    Result := Format(Result);
end;

initialization
  Randomize;

end.
