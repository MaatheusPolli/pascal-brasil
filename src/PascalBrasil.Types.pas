unit PascalBrasil.Types;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Unidades federativas do Brasil.</summary>
  TUF = (ufAC, ufAL, ufAP, ufAM, ufBA, ufCE, ufDF, ufES, ufGO, ufMA, ufMT,
    ufMS, ufMG, ufPA, ufPB, ufPR, ufPE, ufPI, ufRJ, ufRN, ufRS, ufRO, ufRR,
    ufSC, ufSP, ufSE, ufTO);

const
  /// <summary>Siglas das UFs, na mesma ordem de <see cref="TUF"/>.</summary>
  UF_SIGLAS: array[TUF] of string = ('AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF',
    'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ',
    'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO');

/// <summary>Converte uma sigla (ex.: 'SP') em <see cref="TUF"/>.</summary>
/// <returns>True se a sigla for válida.</returns>
function TryStrToUF(const ASigla: string; out AUF: TUF): Boolean;

/// <summary>Retorna apenas os dígitos 0-9 de AValue.</summary>
function OnlyDigits(const AValue: string): string;

implementation

uses
  SysUtils;

function TryStrToUF(const ASigla: string; out AUF: TUF): Boolean;
var
  LUF: TUF;
  LSigla: string;
begin
  LSigla := UpperCase(Trim(ASigla));
  for LUF := Low(TUF) to High(TUF) do
    if UF_SIGLAS[LUF] = LSigla then
    begin
      AUF := LUF;
      Exit(True);
    end;
  Result := False;
end;

function OnlyDigits(const AValue: string): string;
var
  I, LCount: Integer;
begin
  SetLength(Result, Length(AValue));
  LCount := 0;
  for I := 1 to Length(AValue) do
    if CharInSet(AValue[I], ['0'..'9']) then
    begin
      Inc(LCount);
      Result[LCount] := AValue[I];
    end;
  SetLength(Result, LCount);
end;

end.
