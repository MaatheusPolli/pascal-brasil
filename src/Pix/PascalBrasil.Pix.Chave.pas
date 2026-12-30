unit PascalBrasil.Pix.Chave;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  TPixTipoChave = (pcDesconhecida, pcCpf, pcCnpj, pcEmail, pcTelefone, pcEvp);

  TPixChave = record
    Tipo: TPixTipoChave;
    Valor: string;
    /// <summary>Identifica o tipo e retorna a forma canonica para o BR Code.</summary>
    /// <remarks>Em caso de falha, retorna pcDesconhecida e valor vazio.</remarks>
    class function TryIdentificar(const AEntrada: string;
      out AChave: TPixChave): Boolean; overload; static;
    /// <summary>Aceita somente o tipo informado pelo chamador.</summary>
    /// <remarks>Com pcTelefone aceita tambem o numero nacional com DDD, so
    /// digitos ou com a mascara de TMask.Telefone, e acrescenta +55.</remarks>
    class function TryIdentificar(const AEntrada: string; ATipo: TPixTipoChave;
      out AChave: TPixChave): Boolean; overload; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.Cpf, PascalBrasil.Cnpj,
  PascalBrasil.Mask;

function EmailValido(const AEmail: string): Boolean;
const
  ALFANUM = ['a'..'z', '0'..'9'];
  PARTE_LOCAL = ALFANUM + ['.', '!', '#', '$', '''', '*', '+', '/', '=',
    '?', '^', '_', '`', '{', '|', '}', '~', '-'];
var
  LArroba, I, LInicio: Integer;
begin
  LArroba := Pos('@', AEmail);
  if (LArroba < 2) or (LArroba = Length(AEmail)) then
    Exit(False);
  for I := 1 to LArroba - 1 do
    if not CharInSet(AEmail[I], PARTE_LOCAL) then
      Exit(False);

  LInicio := LArroba + 1;
  for I := LInicio to Length(AEmail) do
  begin
    if AEmail[I] = '.' then
    begin
      if (I = LInicio) or (I - LInicio > 63) or (AEmail[I - 1] = '-') then
        Exit(False);
      LInicio := I + 1;
    end
    else if not CharInSet(AEmail[I], ALFANUM) and
      ((AEmail[I] <> '-') or (I = LInicio)) then
      Exit(False);
  end;
  Result := (LInicio <= Length(AEmail)) and
    (Length(AEmail) - LInicio < 63) and (AEmail[Length(AEmail)] <> '-');
end;

function EvpValida(const AValor: string): Boolean;
var
  I: Integer;
begin
  if Length(AValor) <> 36 then
    Exit(False);
  for I := 1 to Length(AValor) do
    case I of
      9, 14, 19, 24:
        if AValor[I] <> '-' then
          Exit(False);
    else
      if not CharInSet(AValor[I], ['0'..'9', 'a'..'f']) then
        Exit(False);
    end;
  Result := True;
end;

function TipoENormalizacao(var AValor: string): TPixTipoChave;
var
  LDocumento, LMinusculo: string;
begin
  Result := pcDesconhecida;
  if Pos('@', AValor) <> 0 then
  begin
    AValor := LowerCase(AValor);
    if EmailValido(AValor) then
      Result := pcEmail;
    Exit;
  end;
  if AValor[1] = '+' then
  begin
    if (Length(AValor) >= 3) and (Length(AValor) <= 16) and
      CharInSet(AValor[2], ['1'..'9']) and (AValor = '+' + OnlyDigits(AValor)) then
      Result := pcTelefone;
    Exit;
  end;

  LMinusculo := LowerCase(AValor);
  if EvpValida(LMinusculo) then
  begin
    AValor := LMinusculo;
    Exit(pcEvp);
  end;

  LDocumento := OnlyDigits(AValor);
  if TCpf.IsValid(LDocumento) and
    ((AValor = LDocumento) or (AValor = TCpf.Format(LDocumento))) then
  begin
    AValor := LDocumento;
    Exit(pcCpf);
  end;
  AValor := UpperCase(AValor);
  LDocumento := TCnpj.Unformat(AValor);
  if TCnpj.IsValid(LDocumento) and
    ((AValor = LDocumento) or (AValor = TCnpj.Format(LDocumento))) then
  begin
    AValor := LDocumento;
    Exit(pcCnpj);
  end;
end;

// DDD sem zeros; celular com 11 digitos comeca em 9, fixo com 10 em 2 a 5.
function NormalizarTelefoneNacional(var AValor: string): Boolean;
var
  LDigitos: string;
begin
  LDigitos := OnlyDigits(AValor);
  Result := ((Length(LDigitos) = 10) or (Length(LDigitos) = 11)) and
    ((AValor = LDigitos) or (AValor = TMask.Telefone(LDigitos))) and
    CharInSet(LDigitos[1], ['1'..'9']) and CharInSet(LDigitos[2], ['1'..'9']);
  if not Result then
    Exit;
  if Length(LDigitos) = 11 then
    Result := LDigitos[3] = '9'
  else
    Result := CharInSet(LDigitos[3], ['2'..'5']);
  if Result then
    AValor := '+55' + LDigitos;
end;

class function TPixChave.TryIdentificar(const AEntrada: string;
  ATipo: TPixTipoChave; out AChave: TPixChave): Boolean;
var
  LValor: string;
begin
  AChave := Default(TPixChave);
  LValor := Trim(AEntrada);
  if (ATipo = pcTelefone) and NormalizarTelefoneNacional(LValor) then
  begin
    AChave.Tipo := pcTelefone;
    AChave.Valor := LValor;
    Exit(True);
  end;
  Result := TryIdentificar(AEntrada, AChave) and (AChave.Tipo = ATipo);
  if not Result then
    AChave := Default(TPixChave);
end;

class function TPixChave.TryIdentificar(const AEntrada: string;
  out AChave: TPixChave): Boolean;
var
  LValor: string;
begin
  AChave := Default(TPixChave);
  LValor := Trim(AEntrada);
  if (LValor = '') or (Length(LValor) > 77) then
    Exit(False);
  AChave.Tipo := TipoENormalizacao(LValor);
  Result := AChave.Tipo <> pcDesconhecida;
  if Result then
    AChave.Valor := LValor;
end;

end.
