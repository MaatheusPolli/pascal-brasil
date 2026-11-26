unit PascalBrasil.Cpf;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Validação, formatação e geração de CPF.</summary>
  /// <example><code>if TCpf.IsValid('529.982.247-25') then ...</code></example>
  TCpf = record
  public
    /// <summary>True se AValue é um CPF válido, com ou sem máscara.</summary>
    /// <remarks>Rejeita sequências repetidas (ex.: 111.111.111-11).</remarks>
    class function IsValid(const AValue: string): Boolean; static;
    /// <summary>Levanta EDocumentoInvalido se AValue não for um CPF válido.</summary>
    class procedure Validate(const AValue: string); static;
    /// <summary>Aplica a máscara 000.000.000-00.</summary>
    /// <exception cref="EDocumentoInvalido">Se não houver exatamente 11 dígitos.</exception>
    class function Format(const AValue: string): string; static;
    /// <summary>Remove a máscara, devolvendo apenas os dígitos.</summary>
    class function Unformat(const AValue: string): string; static;
    /// <summary>Gera um CPF válido aleatório (para testes).</summary>
    /// <param name="AFormatado">Se True, devolve com máscara.</param>
    class function Generate(AFormatado: Boolean = False): string; static;
    /// <summary>Calcula os 2 dígitos verificadores para 9 dígitos-base.</summary>
    class function CalcularDV(const ABase: string): string; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.Exceptions, PascalBrasil.Modulo11;

const
  TAMANHO = 11;
  SEM_CICLO = 99; // pesos do CPF crescem sem reiniciar (2..11)

function SoDigitos(const AValue: string): Boolean;
var
  I: Integer;
begin
  Result := AValue <> '';
  for I := 1 to Length(AValue) do
    if not CharInSet(AValue[I], ['0'..'9']) then
      Exit(False);
end;

function TodosIguais(const AValue: string): Boolean;
begin
  Result := AValue = StringOfChar(AValue[1], Length(AValue));
end;

class function TCpf.CalcularDV(const ABase: string): string;
var
  LValores: TDigitos;
  LDv1, LDv2: Integer;
begin
  if (Length(ABase) <> TAMANHO - 2) or not SoDigitos(ABase) then
    raise EDocumentoInvalido.CreateFmt('Base de CPF inválida: "%s"', [ABase]);
  LValores := TModulo11.DeString(ABase);
  LDv1 := TModulo11.Digito(LValores, SEM_CICLO);
  SetLength(LValores, Length(LValores) + 1);
  LValores[High(LValores)] := LDv1;
  LDv2 := TModulo11.Digito(LValores, SEM_CICLO);
  Result := IntToStr(LDv1) + IntToStr(LDv2);
end;

class function TCpf.Unformat(const AValue: string): string;
begin
  Result := OnlyDigits(AValue);
end;

class function TCpf.IsValid(const AValue: string): Boolean;
var
  LCpf: string;
begin
  LCpf := StringReplace(StringReplace(Trim(AValue), '.', '', [rfReplaceAll]), '-', '', [rfReplaceAll]);
  Result := (Length(LCpf) = TAMANHO) and SoDigitos(LCpf) and not TodosIguais(LCpf)
    and (Copy(LCpf, 10, 2) = CalcularDV(Copy(LCpf, 1, 9)));
end;

class procedure TCpf.Validate(const AValue: string);
begin
  if not IsValid(AValue) then
    raise EDocumentoInvalido.CreateFmt('CPF inválido: "%s"', [AValue]);
end;

class function TCpf.Format(const AValue: string): string;
var
  D: string;
begin
  D := OnlyDigits(AValue);
  if Length(D) <> TAMANHO then
    raise EDocumentoInvalido.CreateFmt('CPF deve ter 11 dígitos: "%s"', [AValue]);
  Result := Copy(D, 1, 3) + '.' + Copy(D, 4, 3) + '.' + Copy(D, 7, 3) + '-' + Copy(D, 10, 2);
end;

class function TCpf.Generate(AFormatado: Boolean): string;
var
  I: Integer;
begin
  repeat
    Result := '';
    for I := 1 to TAMANHO - 2 do
      Result := Result + Chr(Ord('0') + Random(10));
  until not TodosIguais(Result);
  Result := Result + CalcularDV(Result);
  if AFormatado then
    Result := Format(Result);
end;

initialization
  Randomize;

end.
