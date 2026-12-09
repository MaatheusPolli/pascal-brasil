unit PascalBrasil.InscricaoEstadual;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

{ Validação de Inscrição Estadual das 27 UFs.
  Fonte normativa: roteiros de "Conferência de Inscrições Estaduais" do
  SINTEGRA (www.sintegra.gov.br/insc_est.html) e legislação de cada SEFAZ,
  citada no comentário de cada regra. }

interface

uses
  PascalBrasil.Types;

type
  /// <summary>Validação de Inscrição Estadual por UF.</summary>
  /// <example><code>TInscricaoEstadual.IsValid('SP', '110.042.490.114')</code></example>
  TInscricaoEstadual = record
  public
    /// <summary>True se AValor é uma IE válida para a UF (máscara é ignorada).</summary>
    /// <remarks>'ISENTO' retorna False; use <see cref="IsIsento"/>.</remarks>
    class function IsValid(AUF: TUF; const AValor: string): Boolean; overload; static;
    /// <summary>Idem, recebendo a sigla da UF ('SP', 'mg'...). Sigla inválida → False.</summary>
    class function IsValid(const AUF, AValor: string): Boolean; overload; static;
    /// <summary>Levanta EDocumentoInvalido se a IE não for válida para a UF.</summary>
    class procedure Validate(const AUF, AValor: string); static;
    /// <summary>True se AValor é 'ISENTO' (ignorando caixa e espaços).</summary>
    class function IsIsento(const AValor: string): Boolean; static;
    /// <summary>Remove máscara (. - / espaço) e converte para maiúsculas.</summary>
    class function Unformat(const AValor: string): string; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions;

{ ---------- utilitários ---------- }

function Dig(const S: string; APos: Integer): Integer; inline;
begin
  Result := Ord(S[APos]) - Ord('0');
end;

function SoDigitos(const S: string): Boolean;
var
  I: Integer;
begin
  Result := S <> '';
  for I := 1 to Length(S) do
    if not CharInSet(S[I], ['0'..'9']) then
      Exit(False);
end;

/// Soma dos dígitos de S (da esquerda) multiplicados pelos pesos correspondentes.
function Soma(const S: string; const APesos: array of Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(APesos) do
    Inc(Result, Dig(S, I + 1) * APesos[I]);
end;

/// Pesos decrescentes AInicio..2 (ex.: 9,8,...,2).
function Decrescente(AInicio: Integer): TArray<Integer>;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, AInicio - 1);
  for I := 0 to High(Result) do
    Result[I] := AInicio - I;
end;

/// Pesos 2..9 cíclicos, aplicados da direita para a esquerda, para N dígitos.
function Ciclo9(N: Integer): TArray<Integer>;
var
  I, P: Integer;
begin
  Result := nil;
  SetLength(Result, N);
  P := 2;
  for I := N - 1 downto 0 do
  begin
    Result[I] := P;
    if P = 9 then P := 2 else Inc(P);
  end;
end;

/// Regra mais comum: resto &lt; 2 → 0; senão 11 - resto.
function Dv11(ASoma: Integer): Integer;
begin
  Result := ASoma mod 11;
  if Result < 2 then
    Result := 0
  else
    Result := 11 - Result;
end;

/// 9 dígitos, pesos 9..2, Dv11. Usada por CE, ES, MA, MS, PA, PB, PI, SC, SE, TO.
function Padrao9(const S: string): Boolean;
begin
  Result := (Length(S) = 9) and (Dv11(Soma(S, Decrescente(9))) = Dig(S, 9));
end;

function Prefixo(const S: string; const APrefixos: array of string): Boolean;
var
  P: string;
begin
  for P in APrefixos do
    if Copy(S, 1, Length(P)) = P then
      Exit(True);
  Result := False;
end;

{ ---------- regras por UF ---------- }

// AC: 13 dígitos, inicia com 01; 2 DVs, pesos 2..9 cíclicos.
function ValidaAC(const S: string): Boolean;
begin
  Result := (Length(S) = 13) and Prefixo(S, ['01'])
    and (Dv11(Soma(S, Ciclo9(11))) = Dig(S, 12))
    and (Dv11(Soma(S, Ciclo9(12))) = Dig(S, 13));
end;

// AL: 9 dígitos, inicia com 24; DV = (soma * 10) mod 11, 10 → 0.
function ValidaAL(const S: string): Boolean;
var
  D: Integer;
begin
  Result := (Length(S) = 9) and Prefixo(S, ['24']);
  if Result then
  begin
    D := (Soma(S, Decrescente(9)) * 10) mod 11;
    if D = 10 then D := 0;
    Result := D = Dig(S, 9);
  end;
end;

// AP: 9 dígitos, inicia com 03; constantes p/d conforme a faixa da inscrição.
function ValidaAP(const S: string): Boolean;
var
  LBase: Int64;
  P, D, LDv: Integer;
begin
  Result := (Length(S) = 9) and Prefixo(S, ['03']);
  if not Result then Exit;
  LBase := StrToInt64(Copy(S, 1, 8));
  if LBase <= 3017000 then
  begin P := 5; D := 0; end
  else if LBase <= 3019022 then
  begin P := 9; D := 1; end
  else
  begin P := 0; D := 0; end;
  LDv := 11 - ((P + Soma(S, Decrescente(9))) mod 11);
  if LDv = 10 then LDv := 0
  else if LDv = 11 then LDv := D;
  Result := LDv = Dig(S, 9);
end;

// AM: 9 dígitos, pesos 9..2; soma &lt; 11 → DV = 11 - soma.
function ValidaAM(const S: string): Boolean;
var
  LSoma, LDv: Integer;
begin
  Result := Length(S) = 9;
  if not Result then Exit;
  LSoma := Soma(S, Decrescente(9));
  if LSoma < 11 then
    LDv := 11 - LSoma
  else
    LDv := Dv11(LSoma);
  Result := LDv = Dig(S, 9);
end;

// BA: 8 ou 9 dígitos; módulo 10 ou 11 conforme o 1º (8) ou 2º (9) dígito.
// O último DV é calculado primeiro; o penúltimo inclui o último na soma.
function ValidaBA(const S: string): Boolean;
var
  N, LRef, LDv2, LDv1, LSoma: Integer;
  LMod10: Boolean;
  LBase: string;

  function Calc(ASoma: Integer): Integer;
  begin
    if LMod10 then
    begin
      Result := 10 - (ASoma mod 10);
      if Result = 10 then Result := 0;
    end
    else
      Result := Dv11(ASoma);
  end;

begin
  N := Length(S);
  Result := (N = 8) or (N = 9);
  if not Result then Exit;
  if N = 8 then LRef := Dig(S, 1) else LRef := Dig(S, 2);
  LMod10 := LRef in [0, 1, 2, 3, 4, 5, 8];
  LBase := Copy(S, 1, N - 2);
  LDv2 := Calc(Soma(LBase, Decrescente(N - 1)));
  LSoma := Soma(LBase + IntToStr(LDv2), Decrescente(N));
  LDv1 := Calc(LSoma);
  Result := (LDv1 = Dig(S, N - 1)) and (LDv2 = Dig(S, N));
end;

// DF: 13 dígitos, inicia com 07 ou 08; 2 DVs, pesos 2..9 cíclicos.
function ValidaDF(const S: string): Boolean;
begin
  Result := (Length(S) = 13) and Prefixo(S, ['07', '08'])
    and (Dv11(Soma(S, Ciclo9(11))) = Dig(S, 12))
    and (Dv11(Soma(S, Ciclo9(12))) = Dig(S, 13));
end;

// GO: 9 dígitos, inicia com 10, 11, 15 ou 20..29; resto 1 → DV 1 na faixa
// 10103105..10119997, senão 0. Exceção histórica: 11094402 aceita DV 0 ou 1.
function ValidaGO(const S: string): Boolean;
var
  LResto, LDv: Integer;
  LBase: Int64;
begin
  Result := (Length(S) = 9) and Prefixo(S, ['10', '11', '15', '20', '21', '22',
    '23', '24', '25', '26', '27', '28', '29']);
  if not Result then Exit;
  LBase := StrToInt64(Copy(S, 1, 8));
  if (LBase = 11094402) and (Dig(S, 9) in [0, 1]) then Exit(True);
  LResto := Soma(S, Decrescente(9)) mod 11;
  if LResto = 0 then
    LDv := 0
  else if LResto = 1 then
  begin
    if (LBase >= 10103105) and (LBase <= 10119997) then LDv := 1 else LDv := 0;
  end
  else
    LDv := 11 - LResto;
  Result := LDv = Dig(S, 9);
end;

// MT: até 11 dígitos (completa com zeros à esquerda); pesos 2..9 cíclicos.
function ValidaMT(const S: string): Boolean;
var
  T: string;
begin
  Result := (Length(S) >= 9) and (Length(S) <= 11);
  if not Result then Exit;
  T := StringOfChar('0', 11 - Length(S)) + S;
  Result := Dv11(Soma(T, Ciclo9(10))) = Dig(T, 11);
end;

// MG: 13 dígitos. DV1: insere 0 após o município, pesos 1,2 alternados e
// soma dos algarismos dos produtos; DV1 = dezena seguinte - soma.
// DV2: pesos 3,2,11..2 sobre 12 dígitos, Dv11.
function ValidaMG(const S: string): Boolean;
var
  T: string;
  I, P, LSoma, LDv1: Integer;
begin
  Result := Length(S) = 13;
  if not Result then Exit;
  T := Copy(S, 1, 3) + '0' + Copy(S, 4, 8);
  LSoma := 0;
  for I := 1 to 12 do
  begin
    if Odd(I) then P := Dig(T, I) else P := Dig(T, I) * 2;
    Inc(LSoma, (P div 10) + (P mod 10));
  end;
  LDv1 := (10 - (LSoma mod 10)) mod 10;
  Result := (LDv1 = Dig(S, 12))
    and (Dv11(Soma(S, [3, 2, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2])) = Dig(S, 13));
end;

// PR: 10 dígitos; 2 DVs, pesos 2..7 cíclicos.
function ValidaPR(const S: string): Boolean;
begin
  Result := (Length(S) = 10)
    and (Dv11(Soma(S, [3, 2, 7, 6, 5, 4, 3, 2])) = Dig(S, 9))
    and (Dv11(Soma(S, [4, 3, 2, 7, 6, 5, 4, 3, 2])) = Dig(S, 10));
end;

// PE: e-Fisco (9 dígitos, 2 DVs) ou formato antigo CACEPE (14 dígitos, DV
// = 11 - resto; &gt; 9 → subtrai 10).
function ValidaPE(const S: string): Boolean;
var
  LDv: Integer;
begin
  if Length(S) = 9 then
    Result := (Dv11(Soma(S, Decrescente(8))) = Dig(S, 8))
      and (Dv11(Soma(S, Decrescente(9))) = Dig(S, 9))
  else if Length(S) = 14 then
  begin
    LDv := 11 - (Soma(S, [5, 4, 3, 2, 1, 9, 8, 7, 6, 5, 4, 3, 2]) mod 11);
    if LDv > 9 then Dec(LDv, 10);
    Result := LDv = Dig(S, 14);
  end
  else
    Result := False;
end;

// RJ: 8 dígitos, pesos 2,7,6,5,4,3,2.
function ValidaRJ(const S: string): Boolean;
begin
  Result := (Length(S) = 8) and (Dv11(Soma(S, [2, 7, 6, 5, 4, 3, 2])) = Dig(S, 8));
end;

// RN: 9 ou 10 dígitos, inicia com 20; DV = (soma * 10) mod 11, 10 → 0.
function ValidaRN(const S: string): Boolean;
var
  N, D: Integer;
begin
  N := Length(S);
  Result := ((N = 9) or (N = 10)) and Prefixo(S, ['20']);
  if not Result then Exit;
  D := (Soma(S, Decrescente(N)) * 10) mod 11;
  if D = 10 then D := 0;
  Result := D = Dig(S, N);
end;

// RS: 10 dígitos, pesos 2,9..2.
function ValidaRS(const S: string): Boolean;
begin
  Result := (Length(S) = 10) and (Dv11(Soma(S, [2, 9, 8, 7, 6, 5, 4, 3, 2])) = Dig(S, 10));
end;

// RO: 14 dígitos (a partir de 08/2000), pesos 2..9 cíclicos; DV &gt; 9 → -10.
function ValidaRO(const S: string): Boolean;
var
  LDv: Integer;
begin
  Result := Length(S) = 14;
  if not Result then Exit;
  LDv := 11 - (Soma(S, Ciclo9(13)) mod 11);
  if LDv > 9 then Dec(LDv, 10);
  Result := LDv = Dig(S, 14);
end;

// RR: 9 dígitos, inicia com 24; DV = soma(pesos 1..8) mod 9.
function ValidaRR(const S: string): Boolean;
begin
  Result := (Length(S) = 9) and Prefixo(S, ['24'])
    and (Soma(S, [1, 2, 3, 4, 5, 6, 7, 8]) mod 9 = Dig(S, 9));
end;

// SP: industriais/comerciantes (12 dígitos, DVs na 9ª e 12ª posição) ou
// produtor rural ('P' + 8 dígitos + DV + 3 dígitos). DV = algarismo das
// unidades do resto da divisão por 11.
function ValidaSP(const S: string): Boolean;
const
  PESOS1: array[0..7] of Integer = (1, 3, 4, 5, 6, 7, 8, 10);
var
  T: string;
begin
  if (Length(S) = 13) and (S[1] = 'P') then
  begin
    T := Copy(S, 2, 12);
    Result := SoDigitos(T) and ((Soma(T, PESOS1) mod 11) mod 10 = Dig(T, 9));
  end
  else
    Result := (Length(S) = 12) and SoDigitos(S)
      and ((Soma(S, PESOS1) mod 11) mod 10 = Dig(S, 9))
      and ((Soma(S, [3, 2, 10, 9, 8, 7, 6, 5, 4, 3, 2]) mod 11) mod 10 = Dig(S, 12));
end;

// TO: 9 dígitos (atual) ou 11 dígitos (antigo, 3º-4º dígitos = 01, 02, 03 ou
// 99, ignorados no cálculo).
function ValidaTO(const S: string): Boolean;
begin
  if Length(S) = 9 then
    Result := Padrao9(S)
  else if Length(S) = 11 then
    Result := Prefixo(Copy(S, 3, 2), ['01', '02', '03', '99'])
      and Padrao9(Copy(S, 1, 2) + Copy(S, 5, 7))
  else
    Result := False;
end;

{ ---------- API ---------- }

class function TInscricaoEstadual.Unformat(const AValor: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(AValor) do
    if not CharInSet(AValor[I], ['.', '-', '/', ' ']) then
      Result := Result + AValor[I];
  Result := UpperCase(Result);
end;

class function TInscricaoEstadual.IsIsento(const AValor: string): Boolean;
begin
  Result := SameText(Trim(AValor), 'ISENTO');
end;

class function TInscricaoEstadual.IsValid(AUF: TUF; const AValor: string): Boolean;
var
  S: string;
begin
  S := Unformat(AValor);
  if (AUF <> ufSP) and not SoDigitos(S) then
    Exit(False);
  case AUF of
    ufAC: Result := ValidaAC(S);
    ufAL: Result := ValidaAL(S);
    ufAP: Result := ValidaAP(S);
    ufAM: Result := ValidaAM(S);
    ufBA: Result := ValidaBA(S);
    ufCE, ufES, ufPB, ufPI, ufSC, ufSE: Result := Padrao9(S);
    ufDF: Result := ValidaDF(S);
    ufGO: Result := ValidaGO(S);
    ufMA: Result := Prefixo(S, ['12']) and Padrao9(S);
    ufMS: Result := Prefixo(S, ['28', '50']) and Padrao9(S);
    ufMT: Result := ValidaMT(S);
    ufMG: Result := ValidaMG(S);
    ufPA: Result := Prefixo(S, ['15']) and Padrao9(S);
    ufPR: Result := ValidaPR(S);
    ufPE: Result := ValidaPE(S);
    ufRJ: Result := ValidaRJ(S);
    ufRN: Result := ValidaRN(S);
    ufRS: Result := ValidaRS(S);
    ufRO: Result := ValidaRO(S);
    ufRR: Result := ValidaRR(S);
    ufSP: Result := ValidaSP(S);
    ufTO: Result := ValidaTO(S);
  else
    Result := False;
  end;
end;

class function TInscricaoEstadual.IsValid(const AUF, AValor: string): Boolean;
var
  LUF: TUF;
begin
  Result := TryStrToUF(AUF, LUF) and IsValid(LUF, AValor);
end;

class procedure TInscricaoEstadual.Validate(const AUF, AValor: string);
begin
  if not IsValid(AUF, AValor) then
    raise EDocumentoInvalido.CreateFmt('Inscrição estadual inválida para %s: "%s"', [AUF, AValor]);
end;

end.
