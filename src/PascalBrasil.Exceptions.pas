unit PascalBrasil.Exceptions;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

uses
  SysUtils;

type
  /// <summary>Base de todas as exceções da PascalBrasil.</summary>
  EPascalBrasil = class(Exception);

  /// <summary>Documento (CPF, CNPJ, IE...) com formato ou dígito inválido.</summary>
  EDocumentoInvalido = class(EPascalBrasil);

  /// <summary>Parâmetro de entrada inválido (ex.: campo PIX obrigatório vazio).</summary>
  EParametroInvalido = class(EPascalBrasil);

  /// <summary>Falha em consulta a serviço externo (HTTP, JSON inválido, não encontrado).</summary>
  EConsultaFalhou = class(EPascalBrasil)
  private
    FStatusCode: Integer;
  public
    constructor Create(const AMsg: string; AStatusCode: Integer = 0);
    /// <summary>Status HTTP retornado, ou 0 se não houve resposta.</summary>
    property StatusCode: Integer read FStatusCode;
  end;

  /// <summary>Consulta excedeu o tempo limite.</summary>
  ETimeout = class(EConsultaFalhou);

implementation

constructor EConsultaFalhou.Create(const AMsg: string; AStatusCode: Integer);
begin
  inherited Create(AMsg);
  FStatusCode := AStatusCode;
end;

end.
