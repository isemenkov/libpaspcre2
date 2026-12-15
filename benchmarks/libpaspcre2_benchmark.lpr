program libpaspcre2_benchmark;

{$mode objfpc}{$H+}

uses
  SysUtils, DateUtils, libpaspcre2, paspcre2;

type
  TBenchProc = procedure (N : Integer);

const
  EmailPattern = '([\w.+-]+)@([\w-]+)\.(\w+)';
  SmallSubject = 'contact: john.doe+news@example.com, sales@shop.org';

var
  OldMM, CountingMM : TMemoryManager;
  AllocCount : QWord = 0;
  Sink : Int64 = 0;
  LargeText : UTF8String;
  LargeText16 : UnicodeString;
  LargeText32 : UCS4String;
  Email, EmailJit : TRegex8;
  Email16 : TRegex16;
  Email32 : TRegex32;
  Words : TRegex8;

function CountingGetMem (Size : PtrUInt) : Pointer;
begin
  Inc(AllocCount);
  Result := OldMM.GetMem(Size);
end;

function CountingAllocMem (Size : PtrUInt) : Pointer;
begin
  Inc(AllocCount);
  Result := OldMM.AllocMem(Size);
end;

function BuildLargeText (ALines : Integer) : UTF8String;
var
  Index : Integer;
begin
  Result := '';
  for Index := 1 to ALines do
    Result := Result + 'line ' + IntToStr(Index) + ' user' + IntToStr(Index) +
      '@host' + IntToStr(Index mod 7) + '.com lorem ipsum dolor sit amet' +
      LineEnding;
end;

procedure BenchCompile (N : Integer);
var
  Index : Integer;
  Regex : TRegex8;
begin
  for Index := 1 to N do
  begin
    Regex := TRegex8.Create(EmailPattern);
    Inc(Sink, Regex.CaptureCount);
    Regex.Free;
  end;
end;

procedure BenchCompileJit (N : Integer);
var
  Index : Integer;
  Regex : TRegex8;
begin
  for Index := 1 to N do
  begin
    Regex := TRegex8.Create(EmailPattern, [roUtf, roJit]);
    Inc(Sink, Regex.CaptureCount);
    Regex.Free;
  end;
end;

procedure BenchRawMatch (N : Integer);
var
  Code : ppcre2_code_8;
  MatchData : ppcre2_match_data_8;
  ErrorCode, Index : Integer;
  ErrorOffset : PCRE2_SIZE;
  Subject : AnsiString;
begin
  Subject := SmallSubject;
  Code := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar(EmailPattern)),
    PCRE2_ZERO_TERMINATED, PCRE2_UTF, @ErrorCode, @ErrorOffset, nil);
  MatchData := pcre2_match_data_create_from_pattern_8(Code, nil);
  for Index := 1 to N do
    Inc(Sink, pcre2_match_8(Code, PCRE2_SPTR8(PAnsiChar(Subject)),
      Length(Subject), 0, 0, MatchData, nil));
  pcre2_match_data_free_8(MatchData);
  pcre2_code_free_8(Code);
end;

procedure BenchIsMatch (N : Integer);
var
  Index : Integer;
begin
  for Index := 1 to N do
    Inc(Sink, Ord(Email.IsMatch(SmallSubject)));
end;

procedure BenchIsMatchJit (N : Integer);
var
  Index : Integer;
begin
  for Index := 1 to N do
    Inc(Sink, Ord(EmailJit.IsMatch(SmallSubject)));
end;

procedure BenchMatchGroups (N : Integer);
var
  Index : Integer;
  M : TRegex8.TMatch;
begin
  for Index := 1 to N do
  begin
    M := Email.Match(SmallSubject);
    Inc(Sink, Length(M[2]));
  end;
end;

procedure BenchMatchesLarge (N : Integer);
var
  Index : Integer;
  M : TRegex8.TMatch;
begin
  for Index := 1 to N do
    for M in Email.Matches(LargeText) do
      Inc(Sink, M.EndOffset);
end;

procedure BenchMatchesLargeJit (N : Integer);
var
  Index : Integer;
  M : TRegex8.TMatch;
begin
  for Index := 1 to N do
    for M in EmailJit.Matches(LargeText) do
      Inc(Sink, M.EndOffset);
end;

procedure BenchMatchesLarge16 (N : Integer);
var
  Index : Integer;
  M : TRegex16.TMatch;
begin
  for Index := 1 to N do
    for M in Email16.Matches(LargeText16) do
      Inc(Sink, M.EndOffset);
end;

procedure BenchMatchesLarge32 (N : Integer);
var
  Index : Integer;
  M : TRegex32.TMatch;
begin
  for Index := 1 to N do
    for M in Email32.Matches(LargeText32) do
      Inc(Sink, M.EndOffset);
end;

procedure BenchReplaceLarge (N : Integer);
var
  Index : Integer;
begin
  for Index := 1 to N do
    Inc(Sink, Length(Email.Replace(LargeText, '<$1 at $2>')));
end;

procedure BenchSplitLarge (N : Integer);
var
  Index : Integer;
begin
  for Index := 1 to N do
    Inc(Sink, Length(Words.Split(LargeText)));
end;

procedure Run (const AName : String; AProc : TBenchProc; N : Integer);
var
  Start : TDateTime;
  Ms : Int64;
  Allocs : QWord;
  HeapBefore, Leaked : PtrInt;
begin
  AProc(N div 100 + 1);
  HeapBefore := GetFPCHeapStatus.CurrHeapUsed;
  AllocCount := 0;
  Start := Now;
  AProc(N);
  Ms := MilliSecondsBetween(Now, Start);
  Allocs := AllocCount;
  Leaked := PtrInt(GetFPCHeapStatus.CurrHeapUsed) - HeapBefore;
  WriteLn(Format('%-26s %10d %8d %12.1f %10.2f %14d',
    [AName, N, Ms, Ms * 1e6 / N, Allocs / N, Leaked]));
end;

var
  Scale : Integer = 1;

begin
  if ParamCount > 0 then
    Scale := StrToIntDef(ParamStr(1), 1);

  LargeText := BuildLargeText(1000);
  LargeText16 := UnicodeString(LargeText);
  LargeText32 := UnicodeStringToUCS4String(LargeText16);
  Email := TRegex8.Create(EmailPattern);
  EmailJit := TRegex8.Create(EmailPattern, [roUtf, roJit]);
  Email16 := TRegex16.Create(EmailPattern);
  Email32 := TRegex32.Create(UnicodeStringToUCS4String(EmailPattern));
  Words := TRegex8.Create('\s+');

  GetMemoryManager(OldMM);
  CountingMM := OldMM;
  CountingMM.GetMem := @CountingGetMem;
  CountingMM.AllocMem := @CountingAllocMem;
  SetMemoryManager(CountingMM);

  WriteLn(Format('%-26s %10s %8s %12s %10s %14s',
    ['benchmark', 'n', 'ms', 'ns/op', 'allocs/op', 'leaked bytes']));
  Run('compile', @BenchCompile, 20000 * Scale);
  Run('compile jit', @BenchCompileJit, 2000 * Scale);
  Run('pcre2_match_8 (raw)', @BenchRawMatch, 500000 * Scale);
  Run('IsMatch', @BenchIsMatch, 500000 * Scale);
  Run('IsMatch jit', @BenchIsMatchJit, 500000 * Scale);
  Run('Match + group', @BenchMatchGroups, 500000 * Scale);
  Run('Matches 1000 lines', @BenchMatchesLarge, 100 * Scale);
  Run('Matches 1000 lines jit', @BenchMatchesLargeJit, 100 * Scale);
  Run('Matches 1000 lines 16', @BenchMatchesLarge16, 100 * Scale);
  Run('Matches 1000 lines 32', @BenchMatchesLarge32, 100 * Scale);
  Run('Replace 1000 lines', @BenchReplaceLarge, 100 * Scale);
  Run('Split 1000 lines', @BenchSplitLarge, 100 * Scale);

  SetMemoryManager(OldMM);
  Words.Free;
  Email32.Free;
  Email16.Free;
  EmailJit.Free;
  Email.Free;
  if Sink = 0 then
    WriteLn;
end.
