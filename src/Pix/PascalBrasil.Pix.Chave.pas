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
    class function TryIdentificar(const AEntrada: string; out AChave: TPixChave): Boolean; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.Cpf, PascalBrasil.Cnpj;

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
