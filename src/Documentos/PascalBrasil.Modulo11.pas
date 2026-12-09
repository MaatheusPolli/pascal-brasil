unit PascalBrasil.Modulo11;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Valores numéricos das posições de um documento, da esquerda para a direita.</summary>
  TDigitos = array of Integer;

  /// <summary>Núcleo do cálculo de dígito verificador em módulo 11.</summary>
  TModulo11 = record
  public
    /// <summary>Soma ponderada: pesos 2, 3, ... AMaxPeso aplicados da direita
    /// para a esquerda, reiniciando em 2 após AMaxPeso.</summary>
    class function SomaPonderada(const AValores: TDigitos; AMaxPeso: Integer): Integer; static;

    /// <summary>Dígito verificador padrão (CPF/CNPJ): resto &lt; 2 → 0; senão 11 - resto.</summary>
    /// <param name="AMaxPeso">Peso máximo antes de reiniciar em 2. Use um valor
    /// maior que o tamanho da entrada para pesos sem ciclo (CPF).</param>
    class function Digito(const AValores: TDigitos; AMaxPeso: Integer): Integer; static;

    /// <summary>Converte uma string de dígitos '0'..'9' em <see cref="TDigitos"/>.</summary>
    class function DeString(const AValue: string): TDigitos; static;
  end;

implementation

class function TModulo11.SomaPonderada(const AValores: TDigitos; AMaxPeso: Integer): Integer;
var
  I, LPeso: Integer;
begin
  Result := 0;
  LPeso := 2;
  for I := High(AValores) downto 0 do
  begin
    Inc(Result, AValores[I] * LPeso);
    if LPeso < AMaxPeso then
      Inc(LPeso)
    else
      LPeso := 2;
  end;
end;

class function TModulo11.Digito(const AValores: TDigitos; AMaxPeso: Integer): Integer;
var
  LResto: Integer;
begin
  LResto := SomaPonderada(AValores, AMaxPeso) mod 11;
  if LResto < 2 then
    Result := 0
  else
    Result := 11 - LResto;
end;

class function TModulo11.DeString(const AValue: string): TDigitos;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(AValue));
  for I := 1 to Length(AValue) do
    Result[I - 1] := Ord(AValue[I]) - Ord('0');
end;

end.
