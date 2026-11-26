unit PascalBrasil.Mask;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Aplicação e remoção de máscaras, com helpers brasileiros.</summary>
  /// <remarks>
  /// Na máscara, '#' consome o próximo caractere alfanumérico do valor; os
  /// demais caracteres são literais. Aplicação é parcial: para quando o valor
  /// acaba (sem literais sobrando no fim); excesso do valor é descartado.
  /// </remarks>
  TMask = record
  public
    /// <summary>Aplica AMascara sobre os caracteres alfanuméricos de AValor.</summary>
    /// <example><code>TMask.Apply('###.###.###-##', '52998224725') = '529.982.247-25'</code></example>
    class function Apply(const AMascara, AValor: string): string; static;
    /// <summary>Remove tudo que não for letra ou dígito.</summary>
    class function Remove(const AValor: string): string; static;
    /// <summary>Telefone: (11) 91234-5678, (11) 1234-5678, 91234-5678 ou 1234-5678.
    /// Prefixo 55 (DDI) é descartado. Outros tamanhos retornam só os dígitos.</summary>
    class function Telefone(const AValor: string): string; static;
    /// <summary>CEP: 00000-000.</summary>
    class function Cep(const AValor: string): string; static;
    /// <summary>Moeda em reais independente do locale: 'R$ 1.234,56', '-R$ 0,50'.</summary>
    class function Moeda(AValor: Currency): string; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types;

function IsAlfaNum(C: Char): Boolean; inline;
begin
  Result := CharInSet(C, ['0'..'9', 'A'..'Z', 'a'..'z']);
end;

class function TMask.Remove(const AValor: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(AValor) do
    if IsAlfaNum(AValor[I]) then
      Result := Result + AValor[I];
end;

class function TMask.Apply(const AMascara, AValor: string): string;
var
  LLimpo: string;
  I, P: Integer;
begin
  LLimpo := Remove(AValor);
  Result := '';
  P := 1;
  for I := 1 to Length(AMascara) do
  begin
    if P > Length(LLimpo) then
      Break;
    if AMascara[I] = '#' then
    begin
      Result := Result + LLimpo[P];
      Inc(P);
    end
    else
      Result := Result + AMascara[I];
  end;
end;

class function TMask.Telefone(const AValor: string): string;
var
  D: string;
begin
  D := OnlyDigits(AValor);
  if (Length(D) in [12, 13]) and (Copy(D, 1, 2) = '55') then
    Delete(D, 1, 2);
  case Length(D) of
    8: Result := Apply('####-####', D);
    9: Result := Apply('#####-####', D);
    10: Result := Apply('(##) ####-####', D);
    11: Result := Apply('(##) #####-####', D);
  else
    Result := D;
  end;
end;

class function TMask.Cep(const AValor: string): string;
begin
  Result := Apply('#####-###', OnlyDigits(AValor));
end;

class function TMask.Moeda(AValor: Currency): string;
var
  LFs: TFormatSettings;
begin
  LFs := {$IFDEF FPC}DefaultFormatSettings{$ELSE}TFormatSettings.Create{$ENDIF};
  LFs.DecimalSeparator := ',';
  LFs.ThousandSeparator := '.';
  Result := 'R$ ' + FormatFloat('#,##0.00', Abs(AValor), LFs);
  if AValor < 0 then
    Result := '-' + Result;
end;

end.
