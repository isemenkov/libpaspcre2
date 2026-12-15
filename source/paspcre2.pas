(******************************************************************************)
(*                                libPasPCRE2                                 *)
(*                  delphi and object  pascal wrapper around                  *)
(*                Perl-compatible  Regular Expressions library                *)
(*                       (PCRE2)  https://www.pcre.org/                       *)
(*                                                                            *)
(* Copyright (c) 2020 - 2021                                Ivan Semenkov     *)
(* https://github.com/isemenkov/libpaspcre2                 ivan@semenkov.pro *)
(*                                                          Ukraine           *)
(******************************************************************************)
(*                                                                            *)
(* This source  is free software;  you can redistribute  it and/or modify  it *)
(* under the terms of the GNU General Public License as published by the Free *)
(* Software Foundation; either version 3 of the License.                      *)
(*                                                                            *)
(* This code is distributed in the  hope that it will  be useful, but WITHOUT *)
(* ANY  WARRANTY;  without even  the implied  warranty of MERCHANTABILITY  or *)
(* FITNESS FOR A PARTICULAR PURPOSE.  See the  GNU General Public License for *)
(* more details.                                                              *)
(*                                                                            *)
(* A copy  of the  GNU General Public License is available  on the World Wide *)
(* Web at <http://www.gnu.org/copyleft/gpl.html>. You  can also obtain  it by *)
(* writing to the Free Software Foundation, Inc., 51  Franklin Street - Fifth *)
(* Floor, Boston, MA 02110-1335, USA.                                         *)
(*                                                                            *)
(******************************************************************************)

unit paspcre2;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
  {$modeswitch advancedrecords}
{$ELSE}
  {$POINTERMATH ON}
{$ENDIF}

interface

uses
  SysUtils, libpaspcre2;

type
  { Raised for PCRE2 errors. ErrorCode is the PCRE2 error code. }
  EPcre2Error = class(Exception)
  private
    FErrorCode : Integer;
  public
    constructor Create (AErrorCode : Integer; const AMessage : String);

    property ErrorCode : Integer read FErrorCode;
  end;

  { Raised by the regex constructors when the pattern does not compile. Offset
    is the code unit offset in the pattern where the error was detected. }
  ERegexCompileError = class(EPcre2Error)
  private
    FOffset : SizeUInt;
  public
    constructor Create (AErrorCode : Integer; AOffset : SizeUInt;
      const AMessage : String);

    property Offset : SizeUInt read FOffset;
  end;

  { Raised when matching fails with an error, e.g. a match limit is reached or
    the subject is not valid UTF. }
  ERegexMatchError = class(EPcre2Error);

  TRegexOption = (
    roCaseless,
    roMultiline,
    roDotAll,
    roExtended,
    roExtendedMore,
    roUngreedy,
    roAnchored,
    roEndAnchored,
    roNoAutoCapture,
    roDupNames,
    roUtf,
    roUcp,
    roLiteral,
    roMatchInvalidUtf,
    roAllowEmptyClass,
    roDollarEndOnly,
    roFirstLine,
    { JIT compile the pattern. Ignored when PCRE2 is built without JIT. }
    roJit
  );
  TRegexOptions = set of TRegexOption;

  TReplaceOption = (
    { Replace every match, not only the first one. }
    rpGlobal,
    { PCRE2_SUBSTITUTE_EXTENDED replacement syntax. }
    rpExtended,
    { The replacement is literal text, '$' has no special meaning. }
    rpLiteral,
    { Unset groups are replaced by an empty string. }
    rpUnsetEmpty,
    { Unknown groups are treated as unset. }
    rpUnknownUnset
  );
  TReplaceOptions = set of TReplaceOption;

  TRegexOffsets = array of SizeUInt;
  TRegexGroups = array of Integer;

  TRegexGlobalState = record
    Start : SizeUInt;
    Options : Cardinal;
    Finished : Boolean;
    Checked : Boolean;
  end;

  { Code unit independent part of TRegex8, TRegex16 and TRegex32. A regex
    object owns its match data, so one object must not be used from several
    threads at the same time. }
  TCustomRegex = class
  private
    FApi : Pointer;
    FCode : Pointer;
    FMatchData : Pointer;
    FMatchContext : Pointer;
    FCaptureCount : Cardinal;
    FUtf : Boolean;
    FCrLfNewline : Boolean;
    FJit : Boolean;
    FMatchLimit : Cardinal;
    FDepthLimit : Cardinal;
    FHeapLimit : Cardinal;

    procedure ApplyLimits;
    procedure SetMatchLimit (AValue : Cardinal);
    procedure SetDepthLimit (AValue : Cardinal);
    procedure SetHeapLimit (AValue : Cardinal);
    function CodeUnit (ASubject : Pointer; AIndex : SizeUInt) : Cardinal;
    procedure Advance (ASubject : Pointer; ALength : SizeUInt;
      var AOffset : SizeUInt);
  protected
    procedure Compile (AApi : Pointer; APattern : Pointer; ALength : SizeUInt;
      AOptions : TRegexOptions);

    function ErrorMessage (AErrorCode : Integer) : String;
    function Exec (ASubject : Pointer; ALength, AStartOffset : SizeUInt;
      AOptions : Cardinal) : Boolean;
    function ExecNext (ASubject : Pointer; ALength : SizeUInt;
      var AState : TRegexGlobalState) : Boolean;
    function LastOffsets : TRegexOffsets;
    function NameGroups (AName : Pointer) : TRegexGroups;

    { Run pcre2_substitute. Returns False when ABuffer is too small, then
      AOutLength is the buffer size needed, including the terminating zero. }
    function Substitute (ASubject : Pointer; ALength : SizeUInt;
      AReplacement : Pointer; AReplacementLength : SizeUInt;
      AOptions : TReplaceOptions; ABuffer : Pointer;
      var AOutLength : SizeUInt) : Boolean;
  public
    destructor Destroy; override;

    { Number of capture groups in the pattern. }
    property CaptureCount : Cardinal read FCaptureCount;

    { True when the pattern was JIT compiled. }
    property JitCompiled : Boolean read FJit;

    { pcre2_set_match_limit, 0 keeps the library default. }
    property MatchLimit : Cardinal read FMatchLimit write SetMatchLimit;

    { pcre2_set_depth_limit, 0 keeps the library default. }
    property DepthLimit : Cardinal read FDepthLimit write SetDepthLimit;

    { pcre2_set_heap_limit in KiB, 0 keeps the library default. }
    property HeapLimit : Cardinal read FHeapLimit write SetHeapLimit;
  end;

  { Regular expression on UTF-8 or byte strings, offsets count bytes. }
  TRegex8 = class(TCustomRegex)
  public
    type
      TStringArray = array of UTF8String;

      { Result of a match. It keeps a reference to the subject string and to
        the regex, Named needs the regex alive. }
      TMatch = record
      private
        FRegex : TRegex8;
        FSubject : UTF8String;
        FOffsets : TRegexOffsets;

        function GetGroup (AIndex : Integer) : UTF8String;
        function GetNamed (const AName : UTF8String) : UTF8String;
        procedure CheckGroup (AIndex : Integer);
      public
        function Success : Boolean;
        function Value : UTF8String;
        function StartOffset : SizeUInt;
        function EndOffset : SizeUInt;

        { Number of groups including group 0, 0 when the match failed. }
        function GroupCount : Integer;
        function IsGroupSet (AIndex : Integer) : Boolean;

        { Offsets of a group, PCRE2_UNSET when the group is not set. }
        function GroupStartOffset (AIndex : Integer) : SizeUInt;
        function GroupEndOffset (AIndex : Integer) : SizeUInt;

        property Groups[AIndex : Integer] : UTF8String read GetGroup; default;
        property Named[const AName : UTF8String] : UTF8String read GetNamed;
      end;

      TMatchEnumerator = record
      private
        FRegex : TRegex8;
        FSubject : UTF8String;
        FState : TRegexGlobalState;
        FCurrent : TMatch;
      public
        function GetEnumerator : TMatchEnumerator;
        function MoveNext : Boolean;
        property Current : TMatch read FCurrent;
      end;
  private
    FPattern : UTF8String;
  public
    constructor Create (const APattern : UTF8String;
      AOptions : TRegexOptions = [roUtf]);

    function IsMatch (const ASubject : UTF8String; AStartOffset : SizeUInt = 0)
      : Boolean;
    function Match (const ASubject : UTF8String; AStartOffset : SizeUInt = 0)
      : TMatch;
    function Matches (const ASubject : UTF8String; AStartOffset : SizeUInt = 0)
      : TMatchEnumerator;
    function Replace (const ASubject, AReplacement : UTF8String;
      AOptions : TReplaceOptions = [rpGlobal]) : UTF8String;
    function Split (const ASubject : UTF8String) : TStringArray;

    { Number of the first group with this name, -1 when there is none. }
    function GroupIndex (const AName : UTF8String) : Integer;

    property Pattern : UTF8String read FPattern;
  end;

  { Regular expression on UTF-16 strings, offsets count code units. }
  TRegex16 = class(TCustomRegex)
  public
    type
      TStringArray = array of UnicodeString;

      TMatch = record
      private
        FRegex : TRegex16;
        FSubject : UnicodeString;
        FOffsets : TRegexOffsets;

        function GetGroup (AIndex : Integer) : UnicodeString;
        function GetNamed (const AName : UnicodeString) : UnicodeString;
        procedure CheckGroup (AIndex : Integer);
      public
        function Success : Boolean;
        function Value : UnicodeString;
        function StartOffset : SizeUInt;
        function EndOffset : SizeUInt;
        function GroupCount : Integer;
        function IsGroupSet (AIndex : Integer) : Boolean;
        function GroupStartOffset (AIndex : Integer) : SizeUInt;
        function GroupEndOffset (AIndex : Integer) : SizeUInt;

        property Groups[AIndex : Integer] : UnicodeString read GetGroup;
          default;
        property Named[const AName : UnicodeString] : UnicodeString
          read GetNamed;
      end;

      TMatchEnumerator = record
      private
        FRegex : TRegex16;
        FSubject : UnicodeString;
        FState : TRegexGlobalState;
        FCurrent : TMatch;
      public
        function GetEnumerator : TMatchEnumerator;
        function MoveNext : Boolean;
        property Current : TMatch read FCurrent;
      end;
  private
    FPattern : UnicodeString;
  public
    constructor Create (const APattern : UnicodeString;
      AOptions : TRegexOptions = [roUtf]);

    function IsMatch (const ASubject : UnicodeString;
      AStartOffset : SizeUInt = 0) : Boolean;
    function Match (const ASubject : UnicodeString;
      AStartOffset : SizeUInt = 0) : TMatch;
    function Matches (const ASubject : UnicodeString;
      AStartOffset : SizeUInt = 0) : TMatchEnumerator;
    function Replace (const ASubject, AReplacement : UnicodeString;
      AOptions : TReplaceOptions = [rpGlobal]) : UnicodeString;
    function Split (const ASubject : UnicodeString) : TStringArray;
    function GroupIndex (const AName : UnicodeString) : Integer;

    property Pattern : UnicodeString read FPattern;
  end;

  { Regular expression on UTF-32 strings, offsets count code points. Strings
    returned by it end with the zero element UCS4String conversion functions
    expect, a trailing zero element of an argument is not part of the text. }
  TRegex32 = class(TCustomRegex)
  public
    type
      TStringArray = array of UCS4String;

      TMatch = record
      private
        FRegex : TRegex32;
        FSubject : UCS4String;
        FOffsets : TRegexOffsets;

        function GetGroup (AIndex : Integer) : UCS4String;
        function GetNamed (const AName : UCS4String) : UCS4String;
        procedure CheckGroup (AIndex : Integer);
      public
        function Success : Boolean;
        function Value : UCS4String;
        function StartOffset : SizeUInt;
        function EndOffset : SizeUInt;
        function GroupCount : Integer;
        function IsGroupSet (AIndex : Integer) : Boolean;
        function GroupStartOffset (AIndex : Integer) : SizeUInt;
        function GroupEndOffset (AIndex : Integer) : SizeUInt;

        property Groups[AIndex : Integer] : UCS4String read GetGroup; default;
        property Named[const AName : UCS4String] : UCS4String read GetNamed;
      end;

      TMatchEnumerator = record
      private
        FRegex : TRegex32;
        FSubject : UCS4String;
        FState : TRegexGlobalState;
        FCurrent : TMatch;
      public
        function GetEnumerator : TMatchEnumerator;
        function MoveNext : Boolean;
        property Current : TMatch read FCurrent;
      end;
  private
    FPattern : UCS4String;
  public
    constructor Create (const APattern : UCS4String;
      AOptions : TRegexOptions = [roUtf]);

    function IsMatch (const ASubject : UCS4String; AStartOffset : SizeUInt = 0)
      : Boolean;
    function Match (const ASubject : UCS4String; AStartOffset : SizeUInt = 0)
      : TMatch;
    function Matches (const ASubject : UCS4String; AStartOffset : SizeUInt = 0)
      : TMatchEnumerator;
    function Replace (const ASubject, AReplacement : UCS4String;
      AOptions : TReplaceOptions = [rpGlobal]) : UCS4String;
    function Split (const ASubject : UCS4String) : TStringArray;
    function GroupIndex (const AName : UCS4String) : Integer;

    property Pattern : UCS4String read FPattern;
  end;

implementation

type
  TCompileFunc = function (pattern : Pointer; length : PCRE2_SIZE;
    options : Cardinal; errorcode : PInteger; erroroffset : PPCRE2_SIZE;
    ccontext : Pointer) : Pointer; cdecl;
  TFreeProc = procedure (ptr : Pointer); cdecl;
  TPatternInfoFunc = function (code : Pointer; what : Cardinal;
    where : Pointer) : Integer; cdecl;
  TJitCompileFunc = function (code : Pointer; options : Cardinal) : Integer;
    cdecl;
  TCreateFunc = function (ptr : Pointer; gcontext : Pointer) : Pointer; cdecl;
  TContextCreateFunc = function (gcontext : Pointer) : Pointer; cdecl;
  TSetLimitFunc = function (mcontext : Pointer; value : Cardinal) : Integer;
    cdecl;
  TMatchFunc = function (code : Pointer; subject : Pointer;
    length : PCRE2_SIZE; startoffset : PCRE2_SIZE; options : Cardinal;
    match_data : Pointer; mcontext : Pointer) : Integer; cdecl;
  TGetOvectorFunc = function (match_data : Pointer) : PPCRE2_SIZE; cdecl;
  TGetStartCharFunc = function (match_data : Pointer) : PCRE2_SIZE; cdecl;
  TNametableScanFunc = function (code : Pointer; name : Pointer;
    first : PPointer; last : PPointer) : Integer; cdecl;
  TSubstituteFunc = function (code : Pointer; subject : Pointer;
    length : PCRE2_SIZE; startoffset : PCRE2_SIZE; options : Cardinal;
    match_data : Pointer; mcontext : Pointer; replacement : Pointer;
    rlength : PCRE2_SIZE; outputbuffer : Pointer;
    outlengthptr : PPCRE2_SIZE) : Integer; cdecl;
  TGetErrorMessageFunc = function (errorcode : Integer; buffer : Pointer;
    bufflen : PCRE2_SIZE) : Integer; cdecl;

  PApi = ^TApi;
  TApi = record
    UnitSize : Cardinal;
    Compile : TCompileFunc;
    CodeFree : TFreeProc;
    PatternInfo : TPatternInfoFunc;
    JitCompile : TJitCompileFunc;
    MatchDataCreateFromPattern : TCreateFunc;
    MatchDataFree : TFreeProc;
    MatchContextCreate : TContextCreateFunc;
    MatchContextFree : TFreeProc;
    SetMatchLimit : TSetLimitFunc;
    SetDepthLimit : TSetLimitFunc;
    SetHeapLimit : TSetLimitFunc;
    Match : TMatchFunc;
    GetOvectorPointer : TGetOvectorFunc;
    GetStartChar : TGetStartCharFunc;
    NametableScan : TNametableScanFunc;
    Substitute : TSubstituteFunc;
    GetErrorMessage : TGetErrorMessageFunc;
  end;

  TOffsetArray = array [0 .. High(Integer) div SizeOf(SizeUInt) - 1] of
    SizeUInt;
  POffsetArray = ^TOffsetArray;

const
  CompileOptionFlags : array [TRegexOption] of Cardinal = (
    PCRE2_CASELESS,
    PCRE2_MULTILINE,
    PCRE2_DOTALL,
    PCRE2_EXTENDED,
    PCRE2_EXTENDED_MORE,
    PCRE2_UNGREEDY,
    PCRE2_ANCHORED,
    PCRE2_ENDANCHORED,
    PCRE2_NO_AUTO_CAPTURE,
    PCRE2_DUPNAMES,
    PCRE2_UTF,
    PCRE2_UCP,
    PCRE2_LITERAL,
    PCRE2_MATCH_INVALID_UTF,
    PCRE2_ALLOW_EMPTY_CLASS,
    PCRE2_DOLLAR_ENDONLY,
    PCRE2_FIRSTLINE,
    0
  );

  ReplaceOptionFlags : array [TReplaceOption] of Cardinal = (
    PCRE2_SUBSTITUTE_GLOBAL,
    PCRE2_SUBSTITUTE_EXTENDED,
    PCRE2_SUBSTITUTE_LITERAL,
    PCRE2_SUBSTITUTE_UNSET_EMPTY,
    PCRE2_SUBSTITUTE_UNKNOWN_UNSET
  );

  EmptyUnit : Cardinal = 0;

var
  Api8, Api16, Api32 : TApi;

function TextPtr (P : Pointer) : Pointer; {$IFNDEF DEBUG}inline;{$ENDIF}
begin
  if P = nil then
    Result := @EmptyUnit
  else
    Result := P;
end;

function UCS4Length (const AValue : UCS4String) : SizeUInt;
begin
  Result := Length(AValue);
  if (Result > 0) and (AValue[Result - 1] = 0) then
    Dec(Result);
end;

function UCS4Copy (const AValue : UCS4String; AStart, AEnd : SizeUInt)
  : UCS4String;
begin
  Result := nil;
  if AEnd < AStart then
    AEnd := AStart;
  SetLength(Result, AEnd - AStart + 1);
  if AEnd > AStart then
    Move(AValue[AStart], Result[0], (AEnd - AStart) * SizeOf(UCS4Char));
  Result[AEnd - AStart] := 0;
end;

function UCS4Terminated (const AValue : UCS4String) : UCS4String;
begin
  Result := UCS4Copy(AValue, 0, UCS4Length(AValue));
end;

function OffsetsGroupCount (const AOffsets : TRegexOffsets) : Integer;
  {$IFNDEF DEBUG}inline;{$ENDIF}
begin
  Result := Length(AOffsets) div 2;
end;

function OffsetsGroupSet (const AOffsets : TRegexOffsets; AIndex : Integer)
  : Boolean; {$IFNDEF DEBUG}inline;{$ENDIF}
begin
  Result := (AIndex >= 0) and (AIndex < OffsetsGroupCount(AOffsets)) and
    (AOffsets[2 * AIndex] <> PCRE2_UNSET);
end;

procedure CheckGroupIndex (const AOffsets : TRegexOffsets; AIndex : Integer);
begin
  if (AIndex < 0) or (AIndex >= OffsetsGroupCount(AOffsets)) then
    raise EPcre2Error.Create(PCRE2_ERROR_NOSUBSTRING,
      Format('Group %d does not exist', [AIndex]));
end;

procedure RaiseUnknownName;
begin
  raise EPcre2Error.Create(PCRE2_ERROR_NOSUBSTRING, 'Unknown group name');
end;

function FirstSetGroup (const AOffsets : TRegexOffsets;
  const AGroups : TRegexGroups) : Integer;
var
  Index : Integer;
begin
  if Length(AGroups) = 0 then
    RaiseUnknownName;
  for Index := 0 to High(AGroups) do
    if OffsetsGroupSet(AOffsets, AGroups[Index]) then
      Exit(AGroups[Index]);
  Result := -1;
end;

{ EPcre2Error }

constructor EPcre2Error.Create (AErrorCode : Integer; const AMessage : String);
begin
  inherited Create(AMessage);
  FErrorCode := AErrorCode;
end;

{ ERegexCompileError }

constructor ERegexCompileError.Create (AErrorCode : Integer;
  AOffset : SizeUInt; const AMessage : String);
begin
  inherited Create(AErrorCode, AMessage);
  FOffset := AOffset;
end;

{ TCustomRegex }

procedure TCustomRegex.Compile (AApi : Pointer; APattern : Pointer;
  ALength : SizeUInt; AOptions : TRegexOptions);
var
  Api : PApi;
  Flags, AllOptions, Newline : Cardinal;
  Option : TRegexOption;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  FApi := AApi;
  Api := PApi(FApi);

  Flags := 0;
  for Option := Low(TRegexOption) to High(TRegexOption) do
    if Option in AOptions then
      Flags := Flags or CompileOptionFlags[Option];

  ErrorCode := 0;
  ErrorOffset := 0;
  FCode := Api^.Compile(TextPtr(APattern), ALength, Flags, @ErrorCode,
    @ErrorOffset, nil);
  if FCode = nil then
    raise ERegexCompileError.Create(ErrorCode, ErrorOffset,
      Format('PCRE2 compilation failed at offset %d: %s',
      [ErrorOffset, ErrorMessage(ErrorCode)]));

  if roJit in AOptions then
    FJit := Api^.JitCompile(FCode, PCRE2_JIT_COMPLETE) = 0;

  FMatchData := Api^.MatchDataCreateFromPattern(FCode, nil);
  if FMatchData = nil then
    OutOfMemoryError;

  Api^.PatternInfo(FCode, PCRE2_INFO_CAPTURECOUNT, @FCaptureCount);
  AllOptions := 0;
  Api^.PatternInfo(FCode, PCRE2_INFO_ALLOPTIONS, @AllOptions);
  FUtf := (AllOptions and PCRE2_UTF) <> 0;
  Newline := 0;
  Api^.PatternInfo(FCode, PCRE2_INFO_NEWLINE, @Newline);
  FCrLfNewline := (Newline = PCRE2_NEWLINE_ANY) or
    (Newline = PCRE2_NEWLINE_CRLF) or (Newline = PCRE2_NEWLINE_ANYCRLF);
end;

destructor TCustomRegex.Destroy;
begin
  if FApi <> nil then
  begin
    if FMatchContext <> nil then
      PApi(FApi)^.MatchContextFree(FMatchContext);
    if FMatchData <> nil then
      PApi(FApi)^.MatchDataFree(FMatchData);
    if FCode <> nil then
      PApi(FApi)^.CodeFree(FCode);
  end;
  inherited Destroy;
end;

function TCustomRegex.ErrorMessage (AErrorCode : Integer) : String;
var
  Buffer : array [0 .. 1023] of Byte;
  Count, Index : Integer;
begin
  Count := PApi(FApi)^.GetErrorMessage(AErrorCode, @Buffer[0],
    SizeOf(Buffer) div PApi(FApi)^.UnitSize);
  if Count < 0 then
    Exit(Format('PCRE2 error %d', [AErrorCode]));
  SetLength(Result, Count);
  for Index := 0 to Count - 1 do
    Result[Index + 1] := Char(CodeUnit(@Buffer[0], Index) and $7F);
end;

procedure TCustomRegex.ApplyLimits;
var
  Api : PApi;
begin
  Api := PApi(FApi);
  if FMatchContext <> nil then
  begin
    Api^.MatchContextFree(FMatchContext);
    FMatchContext := nil;
  end;
  if (FMatchLimit = 0) and (FDepthLimit = 0) and (FHeapLimit = 0) then
    Exit;

  FMatchContext := Api^.MatchContextCreate(nil);
  if FMatchContext = nil then
    OutOfMemoryError;
  if FMatchLimit <> 0 then
    Api^.SetMatchLimit(FMatchContext, FMatchLimit);
  if FDepthLimit <> 0 then
    Api^.SetDepthLimit(FMatchContext, FDepthLimit);
  if FHeapLimit <> 0 then
    Api^.SetHeapLimit(FMatchContext, FHeapLimit);
end;

procedure TCustomRegex.SetMatchLimit (AValue : Cardinal);
begin
  FMatchLimit := AValue;
  ApplyLimits;
end;

procedure TCustomRegex.SetDepthLimit (AValue : Cardinal);
begin
  FDepthLimit := AValue;
  ApplyLimits;
end;

procedure TCustomRegex.SetHeapLimit (AValue : Cardinal);
begin
  FHeapLimit := AValue;
  ApplyLimits;
end;

function TCustomRegex.CodeUnit (ASubject : Pointer; AIndex : SizeUInt)
  : Cardinal;
begin
  case PApi(FApi)^.UnitSize of
    1 : Result := PByte(ASubject)[AIndex];
    2 : Result := PWord(ASubject)[AIndex];
  else
    Result := PCardinal(ASubject)[AIndex];
  end;
end;

procedure TCustomRegex.Advance (ASubject : Pointer; ALength : SizeUInt;
  var AOffset : SizeUInt);
begin
  if FCrLfNewline and (AOffset + 1 < ALength) and
    (CodeUnit(ASubject, AOffset) = 13) and
    (CodeUnit(ASubject, AOffset + 1) = 10) then
  begin
    Inc(AOffset, 2);
    Exit;
  end;

  Inc(AOffset);
  if not FUtf then
    Exit;
  case PApi(FApi)^.UnitSize of
    1 :
      while (AOffset < ALength) and
        ((CodeUnit(ASubject, AOffset) and $C0) = $80) do
        Inc(AOffset);
    2 :
      if (AOffset < ALength) and
        ((CodeUnit(ASubject, AOffset) and $FC00) = $DC00) then
        Inc(AOffset);
  end;
end;

function TCustomRegex.Exec (ASubject : Pointer; ALength,
  AStartOffset : SizeUInt; AOptions : Cardinal) : Boolean;
var
  ErrorCode : Integer;
begin
  ErrorCode := PApi(FApi)^.Match(FCode, TextPtr(ASubject), ALength,
    AStartOffset, AOptions, FMatchData, FMatchContext);
  if ErrorCode >= 0 then
    Exit(True);
  if ErrorCode = PCRE2_ERROR_NOMATCH then
    Exit(False);
  raise ERegexMatchError.Create(ErrorCode, ErrorMessage(ErrorCode));
end;

function TCustomRegex.ExecNext (ASubject : Pointer; ALength : SizeUInt;
  var AState : TRegexGlobalState) : Boolean;
var
  Ovector : POffsetArray;
  StartChar : SizeUInt;
  Matched : Boolean;
begin
  Result := False;
  while not AState.Finished do
  begin
    { Only the first call validates the subject, a UTF check on every call
      makes iteration quadratic in the subject length. }
    if AState.Checked then
      Matched := Exec(ASubject, ALength, AState.Start,
        AState.Options or PCRE2_NO_UTF_CHECK)
    else
      Matched := Exec(ASubject, ALength, AState.Start, AState.Options);
    AState.Checked := True;

    if Matched then
    begin
      Ovector := POffsetArray(PApi(FApi)^.GetOvectorPointer(FMatchData));
      AState.Options := 0;
      AState.Start := Ovector^[1];
      if Ovector^[0] = Ovector^[1] then
      begin
        if Ovector^[0] >= ALength then
          AState.Finished := True
        else
          AState.Options := PCRE2_NOTEMPTY_ATSTART or PCRE2_ANCHORED;
      end else
      begin
        StartChar := PApi(FApi)^.GetStartChar(FMatchData);
        if AState.Start <= StartChar then
        begin
          if StartChar >= ALength then
            AState.Finished := True
          else
          begin
            AState.Start := StartChar;
            Advance(ASubject, ALength, AState.Start);
          end;
        end;
      end;
      Exit(True);
    end;

    if AState.Options = 0 then
    begin
      AState.Finished := True;
      Exit;
    end;

    { No non-empty match at the position of an empty match, step over one
      character and search again. }
    AState.Options := 0;
    Advance(ASubject, ALength, AState.Start);
  end;
end;

function TCustomRegex.LastOffsets : TRegexOffsets;
var
  Count : SizeUInt;
begin
  Result := nil;
  Count := 2 * (FCaptureCount + 1);
  SetLength(Result, Count);
  Move(PApi(FApi)^.GetOvectorPointer(FMatchData)^, Result[0],
    Count * SizeOf(SizeUInt));
end;

function TCustomRegex.NameGroups (AName : Pointer) : TRegexGroups;
var
  EntrySize, Count, Index : Integer;
  First, Last : Pointer;
  Entry : PByte;
begin
  Result := nil;
  First := nil;
  Last := nil;
  EntrySize := PApi(FApi)^.NametableScan(FCode, TextPtr(AName), @First, @Last);
  if EntrySize <= 0 then
    Exit;
  EntrySize := EntrySize * Integer(PApi(FApi)^.UnitSize);
  Count := (PByte(Last) - PByte(First)) div EntrySize + 1;
  SetLength(Result, Count);
  Entry := First;
  for Index := 0 to Count - 1 do
  begin
    if PApi(FApi)^.UnitSize = 1 then
      Result[Index] := (Entry[0] shl 8) or Entry[1]
    else
      Result[Index] := Integer(CodeUnit(Entry, 0));
    Inc(Entry, EntrySize);
  end;
end;

function TCustomRegex.Substitute (ASubject : Pointer; ALength : SizeUInt;
  AReplacement : Pointer; AReplacementLength : SizeUInt;
  AOptions : TReplaceOptions; ABuffer : Pointer;
  var AOutLength : SizeUInt) : Boolean;
var
  Flags : Cardinal;
  Option : TReplaceOption;
  ErrorCode : Integer;
begin
  Flags := PCRE2_SUBSTITUTE_OVERFLOW_LENGTH;
  for Option := Low(TReplaceOption) to High(TReplaceOption) do
    if Option in AOptions then
      Flags := Flags or ReplaceOptionFlags[Option];

  ErrorCode := PApi(FApi)^.Substitute(FCode, TextPtr(ASubject), ALength, 0,
    Flags, FMatchData, FMatchContext, TextPtr(AReplacement),
    AReplacementLength, ABuffer, @AOutLength);
  if ErrorCode >= 0 then
    Exit(True);
  if ErrorCode = PCRE2_ERROR_NOMEMORY then
    Exit(False);
  raise ERegexMatchError.Create(ErrorCode, ErrorMessage(ErrorCode));
end;

{ TRegex8.TMatch }

procedure TRegex8.TMatch.CheckGroup (AIndex : Integer);
begin
  CheckGroupIndex(FOffsets, AIndex);
end;

function TRegex8.TMatch.Success : Boolean;
begin
  Result := Length(FOffsets) > 0;
end;

function TRegex8.TMatch.Value : UTF8String;
begin
  if Success then
    Result := GetGroup(0)
  else
    Result := '';
end;

function TRegex8.TMatch.StartOffset : SizeUInt;
begin
  Result := GroupStartOffset(0);
end;

function TRegex8.TMatch.EndOffset : SizeUInt;
begin
  Result := GroupEndOffset(0);
end;

function TRegex8.TMatch.GroupCount : Integer;
begin
  Result := OffsetsGroupCount(FOffsets);
end;

function TRegex8.TMatch.IsGroupSet (AIndex : Integer) : Boolean;
begin
  Result := OffsetsGroupSet(FOffsets, AIndex);
end;

function TRegex8.TMatch.GroupStartOffset (AIndex : Integer) : SizeUInt;
begin
  if OffsetsGroupSet(FOffsets, AIndex) then
    Result := FOffsets[2 * AIndex]
  else
    Result := PCRE2_UNSET;
end;

function TRegex8.TMatch.GroupEndOffset (AIndex : Integer) : SizeUInt;
begin
  if OffsetsGroupSet(FOffsets, AIndex) then
    Result := FOffsets[2 * AIndex + 1]
  else
    Result := PCRE2_UNSET;
end;

function TRegex8.TMatch.GetGroup (AIndex : Integer) : UTF8String;
var
  StartPos, EndPos : SizeUInt;
begin
  CheckGroup(AIndex);
  Result := '';
  if not IsGroupSet(AIndex) then
    Exit;
  StartPos := FOffsets[2 * AIndex];
  EndPos := FOffsets[2 * AIndex + 1];
  if EndPos > StartPos then
    Result := Copy(FSubject, StartPos + 1, EndPos - StartPos);
end;

function TRegex8.TMatch.GetNamed (const AName : UTF8String) : UTF8String;
var
  Group : Integer;
begin
  Group := FirstSetGroup(FOffsets, FRegex.NameGroups(Pointer(AName)));
  if Group < 0 then
    Result := ''
  else
    Result := GetGroup(Group);
end;

{ TRegex8.TMatchEnumerator }

function TRegex8.TMatchEnumerator.GetEnumerator : TMatchEnumerator;
begin
  Result := Self;
end;

function TRegex8.TMatchEnumerator.MoveNext : Boolean;
begin
  Result := FRegex.ExecNext(Pointer(FSubject), Length(FSubject), FState);
  if Result then
  begin
    FCurrent.FRegex := FRegex;
    FCurrent.FSubject := FSubject;
    FCurrent.FOffsets := FRegex.LastOffsets;
  end else
    FCurrent.FOffsets := nil;
end;

{ TRegex8 }

constructor TRegex8.Create (const APattern : UTF8String;
  AOptions : TRegexOptions);
begin
  inherited Create;
  FPattern := APattern;
  Compile(@Api8, Pointer(FPattern), Length(FPattern), AOptions);
end;

function TRegex8.IsMatch (const ASubject : UTF8String;
  AStartOffset : SizeUInt) : Boolean;
begin
  Result := Exec(Pointer(ASubject), Length(ASubject), AStartOffset, 0);
end;

function TRegex8.Match (const ASubject : UTF8String; AStartOffset : SizeUInt)
  : TMatch;
begin
  Result.FRegex := Self;
  Result.FSubject := ASubject;
  if Exec(Pointer(ASubject), Length(ASubject), AStartOffset, 0) then
    Result.FOffsets := LastOffsets
  else
    Result.FOffsets := nil;
end;

function TRegex8.Matches (const ASubject : UTF8String;
  AStartOffset : SizeUInt) : TMatchEnumerator;
begin
  Result.FRegex := Self;
  Result.FSubject := ASubject;
  Result.FState.Start := AStartOffset;
  Result.FState.Options := 0;
  Result.FState.Finished := False;
  Result.FState.Checked := False;
  Result.FCurrent.FRegex := Self;
  Result.FCurrent.FSubject := '';
  Result.FCurrent.FOffsets := nil;
end;

function TRegex8.Replace (const ASubject, AReplacement : UTF8String;
  AOptions : TReplaceOptions) : UTF8String;
var
  OutLength : SizeUInt;
begin
  Result := '';
  OutLength := 2 * Length(ASubject) + Length(AReplacement) + 16;
  SetLength(Result, OutLength - 1);
  if not Substitute(Pointer(ASubject), Length(ASubject), Pointer(AReplacement),
    Length(AReplacement), AOptions, Pointer(Result), OutLength) then
  begin
    SetLength(Result, OutLength - 1);
    Substitute(Pointer(ASubject), Length(ASubject), Pointer(AReplacement),
      Length(AReplacement), AOptions, Pointer(Result), OutLength);
  end;
  SetLength(Result, OutLength);
end;

function TRegex8.Split (const ASubject : UTF8String) : TStringArray;
var
  State : TRegexGlobalState;
  Ovector : POffsetArray;
  Count : Integer;
  Last : SizeUInt;
begin
  Result := nil;
  Count := 0;
  Last := 0;
  State.Start := 0;
  State.Options := 0;
  State.Finished := False;
  State.Checked := False;
  while ExecNext(Pointer(ASubject), Length(ASubject), State) do
  begin
    Ovector := POffsetArray(PApi(FApi)^.GetOvectorPointer(FMatchData));
    if (Ovector^[1] <= Ovector^[0]) or (Ovector^[0] < Last) then
      Continue;
    if Count = Length(Result) then
      SetLength(Result, 2 * Count + 4);
    Result[Count] := Copy(ASubject, Last + 1, Ovector^[0] - Last);
    Inc(Count);
    Last := Ovector^[1];
  end;
  SetLength(Result, Count + 1);
  Result[Count] := Copy(ASubject, Last + 1, SizeUInt(Length(ASubject)) - Last);
end;

function TRegex8.GroupIndex (const AName : UTF8String) : Integer;
var
  Groups : TRegexGroups;
begin
  Groups := NameGroups(Pointer(AName));
  if Length(Groups) = 0 then
    Result := -1
  else
    Result := Groups[0];
end;

{ TRegex16.TMatch }

procedure TRegex16.TMatch.CheckGroup (AIndex : Integer);
begin
  CheckGroupIndex(FOffsets, AIndex);
end;

function TRegex16.TMatch.Success : Boolean;
begin
  Result := Length(FOffsets) > 0;
end;

function TRegex16.TMatch.Value : UnicodeString;
begin
  if Success then
    Result := GetGroup(0)
  else
    Result := '';
end;

function TRegex16.TMatch.StartOffset : SizeUInt;
begin
  Result := GroupStartOffset(0);
end;

function TRegex16.TMatch.EndOffset : SizeUInt;
begin
  Result := GroupEndOffset(0);
end;

function TRegex16.TMatch.GroupCount : Integer;
begin
  Result := OffsetsGroupCount(FOffsets);
end;

function TRegex16.TMatch.IsGroupSet (AIndex : Integer) : Boolean;
begin
  Result := OffsetsGroupSet(FOffsets, AIndex);
end;

function TRegex16.TMatch.GroupStartOffset (AIndex : Integer) : SizeUInt;
begin
  if OffsetsGroupSet(FOffsets, AIndex) then
    Result := FOffsets[2 * AIndex]
  else
    Result := PCRE2_UNSET;
end;

function TRegex16.TMatch.GroupEndOffset (AIndex : Integer) : SizeUInt;
begin
  if OffsetsGroupSet(FOffsets, AIndex) then
    Result := FOffsets[2 * AIndex + 1]
  else
    Result := PCRE2_UNSET;
end;

function TRegex16.TMatch.GetGroup (AIndex : Integer) : UnicodeString;
var
  StartPos, EndPos : SizeUInt;
begin
  CheckGroup(AIndex);
  Result := '';
  if not IsGroupSet(AIndex) then
    Exit;
  StartPos := FOffsets[2 * AIndex];
  EndPos := FOffsets[2 * AIndex + 1];
  if EndPos > StartPos then
    Result := Copy(FSubject, StartPos + 1, EndPos - StartPos);
end;

function TRegex16.TMatch.GetNamed (const AName : UnicodeString)
  : UnicodeString;
var
  Group : Integer;
begin
  Group := FirstSetGroup(FOffsets, FRegex.NameGroups(Pointer(AName)));
  if Group < 0 then
    Result := ''
  else
    Result := GetGroup(Group);
end;

{ TRegex16.TMatchEnumerator }

function TRegex16.TMatchEnumerator.GetEnumerator : TMatchEnumerator;
begin
  Result := Self;
end;

function TRegex16.TMatchEnumerator.MoveNext : Boolean;
begin
  Result := FRegex.ExecNext(Pointer(FSubject), Length(FSubject), FState);
  if Result then
  begin
    FCurrent.FRegex := FRegex;
    FCurrent.FSubject := FSubject;
    FCurrent.FOffsets := FRegex.LastOffsets;
  end else
    FCurrent.FOffsets := nil;
end;

{ TRegex16 }

constructor TRegex16.Create (const APattern : UnicodeString;
  AOptions : TRegexOptions);
begin
  inherited Create;
  FPattern := APattern;
  Compile(@Api16, Pointer(FPattern), Length(FPattern), AOptions);
end;

function TRegex16.IsMatch (const ASubject : UnicodeString;
  AStartOffset : SizeUInt) : Boolean;
begin
  Result := Exec(Pointer(ASubject), Length(ASubject), AStartOffset, 0);
end;

function TRegex16.Match (const ASubject : UnicodeString;
  AStartOffset : SizeUInt) : TMatch;
begin
  Result.FRegex := Self;
  Result.FSubject := ASubject;
  if Exec(Pointer(ASubject), Length(ASubject), AStartOffset, 0) then
    Result.FOffsets := LastOffsets
  else
    Result.FOffsets := nil;
end;

function TRegex16.Matches (const ASubject : UnicodeString;
  AStartOffset : SizeUInt) : TMatchEnumerator;
begin
  Result.FRegex := Self;
  Result.FSubject := ASubject;
  Result.FState.Start := AStartOffset;
  Result.FState.Options := 0;
  Result.FState.Finished := False;
  Result.FState.Checked := False;
  Result.FCurrent.FRegex := Self;
  Result.FCurrent.FSubject := '';
  Result.FCurrent.FOffsets := nil;
end;

function TRegex16.Replace (const ASubject, AReplacement : UnicodeString;
  AOptions : TReplaceOptions) : UnicodeString;
var
  OutLength : SizeUInt;
begin
  Result := '';
  OutLength := 2 * Length(ASubject) + Length(AReplacement) + 16;
  SetLength(Result, OutLength - 1);
  if not Substitute(Pointer(ASubject), Length(ASubject), Pointer(AReplacement),
    Length(AReplacement), AOptions, Pointer(Result), OutLength) then
  begin
    SetLength(Result, OutLength - 1);
    Substitute(Pointer(ASubject), Length(ASubject), Pointer(AReplacement),
      Length(AReplacement), AOptions, Pointer(Result), OutLength);
  end;
  SetLength(Result, OutLength);
end;

function TRegex16.Split (const ASubject : UnicodeString) : TStringArray;
var
  State : TRegexGlobalState;
  Ovector : POffsetArray;
  Count : Integer;
  Last : SizeUInt;
begin
  Result := nil;
  Count := 0;
  Last := 0;
  State.Start := 0;
  State.Options := 0;
  State.Finished := False;
  State.Checked := False;
  while ExecNext(Pointer(ASubject), Length(ASubject), State) do
  begin
    Ovector := POffsetArray(PApi(FApi)^.GetOvectorPointer(FMatchData));
    if (Ovector^[1] <= Ovector^[0]) or (Ovector^[0] < Last) then
      Continue;
    if Count = Length(Result) then
      SetLength(Result, 2 * Count + 4);
    Result[Count] := Copy(ASubject, Last + 1, Ovector^[0] - Last);
    Inc(Count);
    Last := Ovector^[1];
  end;
  SetLength(Result, Count + 1);
  Result[Count] := Copy(ASubject, Last + 1, SizeUInt(Length(ASubject)) - Last);
end;

function TRegex16.GroupIndex (const AName : UnicodeString) : Integer;
var
  Groups : TRegexGroups;
begin
  Groups := NameGroups(Pointer(AName));
  if Length(Groups) = 0 then
    Result := -1
  else
    Result := Groups[0];
end;

{ TRegex32.TMatch }

procedure TRegex32.TMatch.CheckGroup (AIndex : Integer);
begin
  CheckGroupIndex(FOffsets, AIndex);
end;

function TRegex32.TMatch.Success : Boolean;
begin
  Result := Length(FOffsets) > 0;
end;

function TRegex32.TMatch.Value : UCS4String;
begin
  if Success then
    Result := GetGroup(0)
  else
    Result := UCS4Copy(nil, 0, 0);
end;

function TRegex32.TMatch.StartOffset : SizeUInt;
begin
  Result := GroupStartOffset(0);
end;

function TRegex32.TMatch.EndOffset : SizeUInt;
begin
  Result := GroupEndOffset(0);
end;

function TRegex32.TMatch.GroupCount : Integer;
begin
  Result := OffsetsGroupCount(FOffsets);
end;

function TRegex32.TMatch.IsGroupSet (AIndex : Integer) : Boolean;
begin
  Result := OffsetsGroupSet(FOffsets, AIndex);
end;

function TRegex32.TMatch.GroupStartOffset (AIndex : Integer) : SizeUInt;
begin
  if OffsetsGroupSet(FOffsets, AIndex) then
    Result := FOffsets[2 * AIndex]
  else
    Result := PCRE2_UNSET;
end;

function TRegex32.TMatch.GroupEndOffset (AIndex : Integer) : SizeUInt;
begin
  if OffsetsGroupSet(FOffsets, AIndex) then
    Result := FOffsets[2 * AIndex + 1]
  else
    Result := PCRE2_UNSET;
end;

function TRegex32.TMatch.GetGroup (AIndex : Integer) : UCS4String;
begin
  CheckGroup(AIndex);
  if IsGroupSet(AIndex) then
    Result := UCS4Copy(FSubject, FOffsets[2 * AIndex],
      FOffsets[2 * AIndex + 1])
  else
    Result := UCS4Copy(nil, 0, 0);
end;

function TRegex32.TMatch.GetNamed (const AName : UCS4String) : UCS4String;
var
  Group : Integer;
begin
  Group := FirstSetGroup(FOffsets,
    FRegex.NameGroups(Pointer(UCS4Terminated(AName))));
  if Group < 0 then
    Result := UCS4Copy(nil, 0, 0)
  else
    Result := GetGroup(Group);
end;

{ TRegex32.TMatchEnumerator }

function TRegex32.TMatchEnumerator.GetEnumerator : TMatchEnumerator;
begin
  Result := Self;
end;

function TRegex32.TMatchEnumerator.MoveNext : Boolean;
begin
  Result := FRegex.ExecNext(Pointer(FSubject), UCS4Length(FSubject), FState);
  if Result then
  begin
    FCurrent.FRegex := FRegex;
    FCurrent.FSubject := FSubject;
    FCurrent.FOffsets := FRegex.LastOffsets;
  end else
    FCurrent.FOffsets := nil;
end;

{ TRegex32 }

constructor TRegex32.Create (const APattern : UCS4String;
  AOptions : TRegexOptions);
begin
  inherited Create;
  FPattern := UCS4Terminated(APattern);
  Compile(@Api32, Pointer(FPattern), UCS4Length(FPattern), AOptions);
end;

function TRegex32.IsMatch (const ASubject : UCS4String;
  AStartOffset : SizeUInt) : Boolean;
begin
  Result := Exec(Pointer(ASubject), UCS4Length(ASubject), AStartOffset, 0);
end;

function TRegex32.Match (const ASubject : UCS4String; AStartOffset : SizeUInt)
  : TMatch;
begin
  Result.FRegex := Self;
  Result.FSubject := ASubject;
  if Exec(Pointer(ASubject), UCS4Length(ASubject), AStartOffset, 0) then
    Result.FOffsets := LastOffsets
  else
    Result.FOffsets := nil;
end;

function TRegex32.Matches (const ASubject : UCS4String;
  AStartOffset : SizeUInt) : TMatchEnumerator;
begin
  Result.FRegex := Self;
  Result.FSubject := ASubject;
  Result.FState.Start := AStartOffset;
  Result.FState.Options := 0;
  Result.FState.Finished := False;
  Result.FState.Checked := False;
  Result.FCurrent.FRegex := Self;
  Result.FCurrent.FSubject := nil;
  Result.FCurrent.FOffsets := nil;
end;

function TRegex32.Replace (const ASubject, AReplacement : UCS4String;
  AOptions : TReplaceOptions) : UCS4String;
var
  SubjectLength, ReplacementLength, OutLength : SizeUInt;
begin
  SubjectLength := UCS4Length(ASubject);
  ReplacementLength := UCS4Length(AReplacement);
  Result := nil;
  OutLength := 2 * SubjectLength + ReplacementLength + 16;
  SetLength(Result, OutLength);
  if not Substitute(Pointer(ASubject), SubjectLength, Pointer(AReplacement),
    ReplacementLength, AOptions, Pointer(Result), OutLength) then
  begin
    SetLength(Result, OutLength);
    Substitute(Pointer(ASubject), SubjectLength, Pointer(AReplacement),
      ReplacementLength, AOptions, Pointer(Result), OutLength);
  end;
  SetLength(Result, OutLength + 1);
  Result[OutLength] := 0;
end;

function TRegex32.Split (const ASubject : UCS4String) : TStringArray;
var
  State : TRegexGlobalState;
  Ovector : POffsetArray;
  Count : Integer;
  Last, SubjectLength : SizeUInt;
begin
  Result := nil;
  Count := 0;
  Last := 0;
  SubjectLength := UCS4Length(ASubject);
  State.Start := 0;
  State.Options := 0;
  State.Finished := False;
  State.Checked := False;
  while ExecNext(Pointer(ASubject), SubjectLength, State) do
  begin
    Ovector := POffsetArray(PApi(FApi)^.GetOvectorPointer(FMatchData));
    if (Ovector^[1] <= Ovector^[0]) or (Ovector^[0] < Last) then
      Continue;
    if Count = Length(Result) then
      SetLength(Result, 2 * Count + 4);
    Result[Count] := UCS4Copy(ASubject, Last, Ovector^[0]);
    Inc(Count);
    Last := Ovector^[1];
  end;
  SetLength(Result, Count + 1);
  Result[Count] := UCS4Copy(ASubject, Last, SubjectLength);
end;

function TRegex32.GroupIndex (const AName : UCS4String) : Integer;
var
  Groups : TRegexGroups;
begin
  Groups := NameGroups(Pointer(UCS4Terminated(AName)));
  if Length(Groups) = 0 then
    Result := -1
  else
    Result := Groups[0];
end;

initialization
  Api8.UnitSize := 1;
  Pointer(Api8.Compile) := @pcre2_compile_8;
  Pointer(Api8.CodeFree) := @pcre2_code_free_8;
  Pointer(Api8.PatternInfo) := @pcre2_pattern_info_8;
  Pointer(Api8.JitCompile) := @pcre2_jit_compile_8;
  Pointer(Api8.MatchDataCreateFromPattern) :=
    @pcre2_match_data_create_from_pattern_8;
  Pointer(Api8.MatchDataFree) := @pcre2_match_data_free_8;
  Pointer(Api8.MatchContextCreate) := @pcre2_match_context_create_8;
  Pointer(Api8.MatchContextFree) := @pcre2_match_context_free_8;
  Pointer(Api8.SetMatchLimit) := @pcre2_set_match_limit_8;
  Pointer(Api8.SetDepthLimit) := @pcre2_set_depth_limit_8;
  Pointer(Api8.SetHeapLimit) := @pcre2_set_heap_limit_8;
  Pointer(Api8.Match) := @pcre2_match_8;
  Pointer(Api8.GetOvectorPointer) := @pcre2_get_ovector_pointer_8;
  Pointer(Api8.GetStartChar) := @pcre2_get_startchar_8;
  Pointer(Api8.NametableScan) := @pcre2_substring_nametable_scan_8;
  Pointer(Api8.Substitute) := @pcre2_substitute_8;
  Pointer(Api8.GetErrorMessage) := @pcre2_get_error_message_8;

  Api16.UnitSize := 2;
  Pointer(Api16.Compile) := @pcre2_compile_16;
  Pointer(Api16.CodeFree) := @pcre2_code_free_16;
  Pointer(Api16.PatternInfo) := @pcre2_pattern_info_16;
  Pointer(Api16.JitCompile) := @pcre2_jit_compile_16;
  Pointer(Api16.MatchDataCreateFromPattern) :=
    @pcre2_match_data_create_from_pattern_16;
  Pointer(Api16.MatchDataFree) := @pcre2_match_data_free_16;
  Pointer(Api16.MatchContextCreate) := @pcre2_match_context_create_16;
  Pointer(Api16.MatchContextFree) := @pcre2_match_context_free_16;
  Pointer(Api16.SetMatchLimit) := @pcre2_set_match_limit_16;
  Pointer(Api16.SetDepthLimit) := @pcre2_set_depth_limit_16;
  Pointer(Api16.SetHeapLimit) := @pcre2_set_heap_limit_16;
  Pointer(Api16.Match) := @pcre2_match_16;
  Pointer(Api16.GetOvectorPointer) := @pcre2_get_ovector_pointer_16;
  Pointer(Api16.GetStartChar) := @pcre2_get_startchar_16;
  Pointer(Api16.NametableScan) := @pcre2_substring_nametable_scan_16;
  Pointer(Api16.Substitute) := @pcre2_substitute_16;
  Pointer(Api16.GetErrorMessage) := @pcre2_get_error_message_16;

  Api32.UnitSize := 4;
  Pointer(Api32.Compile) := @pcre2_compile_32;
  Pointer(Api32.CodeFree) := @pcre2_code_free_32;
  Pointer(Api32.PatternInfo) := @pcre2_pattern_info_32;
  Pointer(Api32.JitCompile) := @pcre2_jit_compile_32;
  Pointer(Api32.MatchDataCreateFromPattern) :=
    @pcre2_match_data_create_from_pattern_32;
  Pointer(Api32.MatchDataFree) := @pcre2_match_data_free_32;
  Pointer(Api32.MatchContextCreate) := @pcre2_match_context_create_32;
  Pointer(Api32.MatchContextFree) := @pcre2_match_context_free_32;
  Pointer(Api32.SetMatchLimit) := @pcre2_set_match_limit_32;
  Pointer(Api32.SetDepthLimit) := @pcre2_set_depth_limit_32;
  Pointer(Api32.SetHeapLimit) := @pcre2_set_heap_limit_32;
  Pointer(Api32.Match) := @pcre2_match_32;
  Pointer(Api32.GetOvectorPointer) := @pcre2_get_ovector_pointer_32;
  Pointer(Api32.GetStartChar) := @pcre2_get_startchar_32;
  Pointer(Api32.NametableScan) := @pcre2_substring_nametable_scan_32;
  Pointer(Api32.Substitute) := @pcre2_substitute_32;
  Pointer(Api32.GetErrorMessage) := @pcre2_get_error_message_32;
end.
