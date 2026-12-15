unit testcase_wrapper;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  SysUtils, fpcunit, testregistry, testhelpers, libpaspcre2, paspcre2;

type
  TRegex8TestCase = class(TLeakCheckTestCase)
  private
    procedure CompileBroken;
    procedure MatchInvalidUtf;
    procedure GroupOutOfRange;
    procedure UnknownName;
    procedure MatchPastEnd;
    procedure MatchesPastEnd;
    procedure ReplaceBadReference;
    procedure MatchesInvalidUtfLater;
  published
    procedure TestIsMatch;
    procedure TestIsMatchStartOffset;
    procedure TestMatchGroups;
    procedure TestMatchFailed;
    procedure TestUnsetGroup;
    procedure TestNamedGroups;
    procedure TestDuplicateNames;
    procedure TestGroupIndex;
    procedure TestCaptureCount;
    procedure TestOptions;
    procedure TestLiteral;
    procedure TestUtf8Offsets;
    procedure TestMatches;
    procedure TestMatchesEmpty;
    procedure TestMatchesEmptyUtf8;
    procedure TestMatchesCrLf;
    procedure TestMatchesNoMatch;
    procedure TestMatchesOutlivesLoop;
    procedure TestMatchesValidatesWholeSubject;
    procedure TestMatchesLargeSubject;
    procedure TestReplace;
    procedure TestReplaceFirst;
    procedure TestReplaceGrowsBuffer;
    procedure TestReplaceNamedAndExtended;
    procedure TestReplaceLiteral;
    procedure TestReplaceEmptySubject;
    procedure TestSplit;
    procedure TestSplitNoMatch;
    procedure TestSplitEmptyMatches;
    procedure TestEmptyPattern;
    procedure TestCompileError;
    procedure TestInvalidUtf;
    procedure TestMatchInvalidUtfOption;
    procedure TestGroupErrors;
    procedure TestBadStartOffset;
    procedure TestBadReplacement;
    procedure TestMatchLimit;
    procedure TestJit;
    procedure TestPattern;
  end;

  TRegex16TestCase = class(TLeakCheckTestCase)
  published
    procedure TestMatch;
    procedure TestSurrogates;
    procedure TestMatchesEmptySurrogates;
    procedure TestNamed;
    procedure TestReplace;
    procedure TestSplit;
    procedure TestCompileError;
  end;

  TRegex32TestCase = class(TLeakCheckTestCase)
  private
    function U (const AValue : UnicodeString) : UCS4String;
    function S (const AValue : UCS4String) : UnicodeString;
  published
    procedure TestMatch;
    procedure TestCodePointOffsets;
    procedure TestUnterminatedSubject;
    procedure TestNamed;
    procedure TestMatches;
    procedure TestReplace;
    procedure TestReplaceGrowsBuffer;
    procedure TestSplit;
    procedure TestEmptyResultTerminated;
  end;

implementation

{ TRegex8TestCase }

procedure TRegex8TestCase.CompileBroken;
begin
  TRegex8.Create('a(b').Free;
end;

procedure TRegex8TestCase.MatchInvalidUtf;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('a');
  try
    Regex.IsMatch(UTF8String(#$FF'a'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.GroupOutOfRange;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('(a)');
  try
    Regex.Match('a')[2];
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.UnknownName;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('(?<x>a)');
  try
    Regex.Match('a').Named['y'];
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.MatchPastEnd;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('a');
  try
    Regex.IsMatch('abc', 4);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.MatchesPastEnd;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('a');
  try
    for M in Regex.Matches('abc', 4) do
      ;
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.ReplaceBadReference;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('a');
  try
    Regex.Replace('abc', '$5');
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.MatchesInvalidUtfLater;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('a');
  try
    for M in Regex.Matches(UTF8String('a a a '#$FF)) do
      ;
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestIsMatch;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('^\d{3}-\d{4}$');
  try
    AssertTrue(Regex.IsMatch('555-1234'));
    AssertFalse(Regex.IsMatch('555-12345'));
    AssertFalse(Regex.IsMatch(''));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestIsMatchStartOffset;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('b');
  try
    AssertTrue(Regex.IsMatch('abc', 1));
    AssertFalse(Regex.IsMatch('abc', 2));
    AssertFalse(Regex.IsMatch('abc', 3));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchGroups;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('(\w+)@(\w+)\.com');
  try
    M := Regex.Match('mail: john@example.com!');
    AssertTrue(M.Success);
    AssertEquals('john@example.com', M.Value);
    AssertEquals(6, M.StartOffset);
    AssertEquals(22, M.EndOffset);
    AssertEquals(3, M.GroupCount);
    AssertEquals('john', M[1]);
    AssertEquals('example', M.Groups[2]);
    AssertEquals(11, M.GroupStartOffset(2));
    AssertEquals(18, M.GroupEndOffset(2));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchFailed;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('x(y)');
  try
    M := Regex.Match('abc');
    AssertFalse(M.Success);
    AssertEquals('', M.Value);
    AssertEquals(0, M.GroupCount);
    AssertTrue(M.StartOffset = PCRE2_UNSET);
    AssertFalse(M.IsGroupSet(0));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestUnsetGroup;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('(a)|(b)(c)?');
  try
    M := Regex.Match('b');
    AssertTrue(M.Success);
    AssertEquals(4, M.GroupCount);
    AssertFalse(M.IsGroupSet(1));
    AssertTrue(M.IsGroupSet(2));
    AssertFalse(M.IsGroupSet(3));
    AssertEquals('', M[1]);
    AssertEquals('b', M[2]);
    AssertEquals('', M[3]);
    AssertTrue(M.GroupStartOffset(1) = PCRE2_UNSET);
    AssertTrue(M.GroupEndOffset(3) = PCRE2_UNSET);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestNamedGroups;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})');
  try
    M := Regex.Match('date: 2024-05-17');
    AssertEquals('2024', M.Named['year']);
    AssertEquals('05', M.Named['month']);
    AssertEquals('17', M.Named['day']);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestDuplicateNames;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('(?<n>a)x|(?<n>b)y', [roUtf, roDupNames]);
  try
    M := Regex.Match('by');
    AssertEquals('b', M.Named['n']);
    M := Regex.Match('ax');
    AssertEquals('a', M.Named['n']);
    AssertEquals(1, Regex.GroupIndex('n'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestGroupIndex;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('(x)(?<second>y)(?<third>z)');
  try
    AssertEquals(2, Regex.GroupIndex('second'));
    AssertEquals(3, Regex.GroupIndex('third'));
    AssertEquals(-1, Regex.GroupIndex('missing'));
    AssertEquals(-1, Regex.GroupIndex(''));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestCaptureCount;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('(a)(?:b)(c(d))');
  try
    AssertEquals(3, Integer(Regex.CaptureCount));
  finally
    Regex.Free;
  end;
  Regex := TRegex8.Create('(a)(b)', [roNoAutoCapture]);
  try
    AssertEquals(0, Integer(Regex.CaptureCount));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestOptions;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('hello', [roCaseless]);
  try
    AssertTrue(Regex.IsMatch('HeLLo'));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('^b$', [roMultiline]);
  try
    AssertTrue(Regex.IsMatch('a' + #10 + 'b' + #10 + 'c'));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('a.c', [roDotAll]);
  try
    AssertTrue(Regex.IsMatch('a' + #10 + 'c'));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('a  b # comment', [roExtended]);
  try
    AssertTrue(Regex.IsMatch('ab'));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('a+', [roUngreedy]);
  try
    AssertEquals('a', Regex.Match('aaa').Value);
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('b', [roAnchored]);
  try
    AssertFalse(Regex.IsMatch('ab'));
    AssertTrue(Regex.IsMatch('ab', 1));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('\w', [roUtf, roUcp]);
  try
    AssertEquals('ж', Regex.Match('-ж').Value);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestLiteral;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('a.b*', [roLiteral]);
  try
    AssertFalse(Regex.IsMatch('axbb'));
    AssertTrue(Regex.IsMatch('xa.b*x'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestUtf8Offsets;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('(.)ö');
  try
    M := Regex.Match('aäöb');
    AssertEquals('äö', M.Value);
    AssertEquals('ä', M[1]);
    AssertEquals(1, M.StartOffset);
    AssertEquals(5, M.EndOffset);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatches;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
  Found : String;
begin
  Regex := TRegex8.Create('(\d+)');
  try
    Found := '';
    for M in Regex.Matches('a1 b22 c333') do
      Found := Found + M[1] + '@' + IntToStr(M.StartOffset) + ';';
    AssertEquals('1@1;22@4;333@8;', Found);

    Found := '';
    for M in Regex.Matches('a1 b22 c333', 3) do
      Found := Found + M.Value + ';';
    AssertEquals('22;333;', Found);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchesEmpty;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
  Found : String;
begin
  Regex := TRegex8.Create('a*');
  try
    Found := '';
    for M in Regex.Matches('baac') do
      Found := Found + '[' + M.Value + ']';
    AssertEquals('[][aa][][]', Found);

    Found := '';
    for M in Regex.Matches('') do
      Found := Found + '[' + M.Value + ']';
    AssertEquals('[]', Found);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchesEmptyUtf8;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
  Count : Integer;
begin
  Regex := TRegex8.Create('x*');
  try
    Count := 0;
    for M in Regex.Matches('ж€') do
    begin
      AssertEquals('', M.Value);
      Inc(Count);
    end;
    AssertEquals(3, Count);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchesCrLf;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
  Found : String;
begin
  Regex := TRegex8.Create('(*CRLF)^', [roUtf, roMultiline]);
  try
    Found := '';
    for M in Regex.Matches('a' + #13#10 + 'b') do
      Found := Found + IntToStr(M.StartOffset) + ';';
    AssertEquals('0;3;', Found);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchesNoMatch;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
  Count : Integer;
begin
  Regex := TRegex8.Create('z');
  try
    Count := 0;
    for M in Regex.Matches('abc') do
      Inc(Count);
    AssertEquals(0, Count);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchesOutlivesLoop;
var
  Regex : TRegex8;
  M, Saved : TRegex8.TMatch;
  Index : Integer;
begin
  Regex := TRegex8.Create('(?<w>\w)');
  try
    Index := 0;
    for M in Regex.Matches('xyz') do
    begin
      if Index = 1 then
        Saved := M;
      Regex.IsMatch('q');
      Inc(Index);
    end;
    AssertEquals(3, Index);
    AssertEquals('y', Saved.Value);
    AssertEquals('y', Saved.Named['w']);
    AssertEquals(1, Saved.StartOffset);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestMatchesValidatesWholeSubject;
begin
  AssertException(ERegexMatchError, @MatchesInvalidUtfLater);
end;

procedure TRegex8TestCase.TestMatchesLargeSubject;
var
  Regex : TRegex8;
  M : TRegex8.TMatch;
  Subject : UTF8String;
  Index, Count : Integer;
begin
  Subject := '';
  for Index := 1 to 2000 do
    Subject := Subject + 'ж' + IntToStr(Index) + ' ';
  Regex := TRegex8.Create('ж(\d+)', [roUtf, roJit]);
  try
    Count := 0;
    for M in Regex.Matches(Subject) do
    begin
      Inc(Count);
      AssertEquals(IntToStr(Count), M[1]);
    end;
    AssertEquals(2000, Count);
    AssertEquals(2001, Length(Regex.Split(Subject)));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestReplace;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('(\w+)@(\w+)');
  try
    AssertEquals('b at a, d at c', Regex.Replace('a@b, c@d', '$2 at $1'));
    AssertEquals('nothing', Regex.Replace('nothing', '$1'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestReplaceFirst;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('o');
  try
    AssertEquals('f0o', Regex.Replace('foo', '0', []));
    AssertEquals('f00', Regex.Replace('foo', '0'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestReplaceGrowsBuffer;
var
  Regex : TRegex8;
  Subject, Expected : UTF8String;
  Index : Integer;
begin
  Regex := TRegex8.Create('a');
  try
    Subject := StringOfChar('a', 1000);
    Expected := '';
    for Index := 1 to Length(Subject) do
      Expected := Expected + '<ä>';
    AssertEquals(String(Expected), String(Regex.Replace(Subject, '<ä>')));
    AssertEquals('', Regex.Replace('', 'xyz'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestReplaceNamedAndExtended;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('(?<first>\w+) (?<last>\w+)');
  try
    AssertEquals('Doe, John', Regex.Replace('John Doe', '${last}, ${first}'));
    AssertEquals('DOE john', Regex.Replace('John Doe', '\U${last}\E \L$1',
      [rpExtended]));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestReplaceLiteral;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('x');
  try
    AssertEquals('a$1b', Regex.Replace('axb', '$1', [rpLiteral]));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestReplaceEmptySubject;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('^');
  try
    AssertEquals('>', Regex.Replace('', '>'));
    AssertEquals('>abc', Regex.Replace('abc', '>'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestSplit;
var
  Regex : TRegex8;
  Parts : TRegex8.TStringArray;
begin
  Regex := TRegex8.Create('\s*,\s*');
  try
    Parts := Regex.Split('a , b,c ,, d');
    AssertEquals(5, Length(Parts));
    AssertEquals('a', Parts[0]);
    AssertEquals('b', Parts[1]);
    AssertEquals('c', Parts[2]);
    AssertEquals('', Parts[3]);
    AssertEquals('d', Parts[4]);

    Parts := Regex.Split(',x,');
    AssertEquals(3, Length(Parts));
    AssertEquals('', Parts[0]);
    AssertEquals('x', Parts[1]);
    AssertEquals('', Parts[2]);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestSplitNoMatch;
var
  Regex : TRegex8;
  Parts : TRegex8.TStringArray;
begin
  Regex := TRegex8.Create(';');
  try
    Parts := Regex.Split('abc');
    AssertEquals(1, Length(Parts));
    AssertEquals('abc', Parts[0]);

    Parts := Regex.Split('');
    AssertEquals(1, Length(Parts));
    AssertEquals('', Parts[0]);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestSplitEmptyMatches;
var
  Regex : TRegex8;
  Parts : TRegex8.TStringArray;
begin
  Regex := TRegex8.Create('x*');
  try
    Parts := Regex.Split('axxb');
    AssertEquals(2, Length(Parts));
    AssertEquals('a', Parts[0]);
    AssertEquals('b', Parts[1]);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestEmptyPattern;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('');
  try
    AssertTrue(Regex.IsMatch(''));
    AssertTrue(Regex.IsMatch('abc'));
    AssertEquals('-a-b-', Regex.Replace('ab', '-'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestCompileError;
var
  Error : ERegexCompileError;
begin
  AssertException(ERegexCompileError, @CompileBroken);
  try
    CompileBroken;
    Fail('No exception');
  except
    on E : ERegexCompileError do
    begin
      Error := E;
      AssertEquals(PCRE2_ERROR_MISSING_CLOSING_PARENTHESIS, Error.ErrorCode);
      AssertEquals(3, Error.Offset);
      AssertTrue(Pos('missing closing parenthesis', Error.Message) > 0);
    end;
  end;
end;

procedure TRegex8TestCase.TestInvalidUtf;
begin
  AssertException(ERegexMatchError, @MatchInvalidUtf);
end;

procedure TRegex8TestCase.TestMatchInvalidUtfOption;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('a', [roUtf, roMatchInvalidUtf]);
  try
    AssertTrue(Regex.IsMatch(UTF8String(#$FF'a')));
    AssertEquals('x', Regex.Replace(UTF8String('a'), 'x'));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('\xff', []);
  try
    AssertTrue(Regex.IsMatch(UTF8String(#$FF)));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestGroupErrors;
begin
  AssertException(EPcre2Error, @GroupOutOfRange);
  AssertException(EPcre2Error, @UnknownName);
end;

procedure TRegex8TestCase.TestBadStartOffset;
begin
  AssertException(ERegexMatchError, @MatchPastEnd);
  AssertException(ERegexMatchError, @MatchesPastEnd);
end;

procedure TRegex8TestCase.TestBadReplacement;
begin
  AssertException(ERegexMatchError, @ReplaceBadReference);
end;

procedure TRegex8TestCase.TestMatchLimit;
var
  Regex : TRegex8;
  Subject : UTF8String;
begin
  Subject := StringOfChar('a', 30) + 'b';
  Regex := TRegex8.Create('(a+)+$');
  try
    Regex.MatchLimit := 1000;
    AssertEquals(1000, Integer(Regex.MatchLimit));
    try
      Regex.IsMatch(Subject);
      Fail('No exception');
    except
      on E : ERegexMatchError do
        AssertEquals(PCRE2_ERROR_MATCHLIMIT, E.ErrorCode);
    end;
    Regex.MatchLimit := 0;
    Regex.DepthLimit := 2;
    try
      Regex.IsMatch(Subject);
      Fail('No exception');
    except
      on E : ERegexMatchError do
        AssertEquals(PCRE2_ERROR_DEPTHLIMIT, E.ErrorCode);
    end;
    Regex.DepthLimit := 0;
    Regex.HeapLimit := 1000;
    AssertFalse(Regex.IsMatch('aab'));
    Regex.HeapLimit := 0;
    AssertTrue(Regex.IsMatch('aaa'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestJit;
var
  Regex : TRegex8;
  JitAvailable : Cardinal;
  M : TRegex8.TMatch;
  Count : Integer;
begin
  JitAvailable := 0;
  pcre2_config_8(PCRE2_CONFIG_JIT, @JitAvailable);
  Regex := TRegex8.Create('(\d+)', [roUtf, roJit]);
  try
    AssertTrue((JitAvailable = 1) = Regex.JitCompiled);
    AssertEquals('42', Regex.Match('x42y')[1]);
    Count := 0;
    for M in Regex.Matches('1 2 3') do
      Inc(Count);
    AssertEquals(3, Count);
    AssertEquals('<1> <2>', Regex.Replace('1 2', '<$1>'));
  finally
    Regex.Free;
  end;

  Regex := TRegex8.Create('a');
  try
    AssertFalse(Regex.JitCompiled);
  finally
    Regex.Free;
  end;
end;

procedure TRegex8TestCase.TestPattern;
var
  Regex : TRegex8;
begin
  Regex := TRegex8.Create('a+b');
  try
    AssertEquals('a+b', Regex.Pattern);
  finally
    Regex.Free;
  end;
end;

{ TRegex16TestCase }

procedure TRegex16TestCase.TestMatch;
var
  Regex : TRegex16;
  M : TRegex16.TMatch;
begin
  Regex := TRegex16.Create('(\w+)=(\d+)');
  try
    M := Regex.Match('key=42');
    AssertTrue(M.Success);
    AssertEquals('key', String(M[1]));
    AssertEquals('42', String(M[2]));
    AssertEquals(4, M.GroupStartOffset(2));
    AssertFalse(Regex.IsMatch('key='));
  finally
    Regex.Free;
  end;
end;

procedure TRegex16TestCase.TestSurrogates;
var
  Regex : TRegex16;
  Subject : UnicodeString;
  M : TRegex16.TMatch;
begin
  Subject := 'a' + WideChar($D834) + WideChar($DD1E) + 'b';
  Regex := TRegex16.Create('a(.)b');
  try
    M := Regex.Match(Subject);
    AssertTrue(M.Success);
    AssertEquals(2, Length(M[1]));
    AssertEquals(1, M.GroupStartOffset(1));
    AssertEquals(3, M.GroupEndOffset(1));
  finally
    Regex.Free;
  end;
end;

procedure TRegex16TestCase.TestMatchesEmptySurrogates;
var
  Regex : TRegex16;
  M : TRegex16.TMatch;
  Offsets : String;
begin
  Regex := TRegex16.Create('x*');
  try
    Offsets := '';
    for M in Regex.Matches(WideChar($D834) + WideChar($DD1E) + 'y') do
      Offsets := Offsets + IntToStr(M.StartOffset) + ';';
    AssertEquals('0;2;3;', Offsets);
  finally
    Regex.Free;
  end;
end;

procedure TRegex16TestCase.TestNamed;
var
  Regex : TRegex16;
begin
  Regex := TRegex16.Create('(?<имя>\w+)', [roUtf, roUcp]);
  try
    AssertEquals('мир', UTF8Encode(Regex.Match('-мир-').Named['имя']));
    AssertEquals(1, Regex.GroupIndex('имя'));
  finally
    Regex.Free;
  end;
end;

procedure TRegex16TestCase.TestReplace;
var
  Regex : TRegex16;
begin
  Regex := TRegex16.Create('ö');
  try
    AssertEquals('Toast', UTF8Encode(Regex.Replace('Töst', 'oa')));
    AssertEquals('', UTF8Encode(Regex.Replace('', 'x')));
  finally
    Regex.Free;
  end;
end;

procedure TRegex16TestCase.TestSplit;
var
  Regex : TRegex16;
  Parts : TRegex16.TStringArray;
begin
  Regex := TRegex16.Create('\|');
  try
    Parts := Regex.Split('α|β|');
    AssertEquals(3, Length(Parts));
    AssertEquals('α', UTF8Encode(Parts[0]));
    AssertEquals('β', UTF8Encode(Parts[1]));
    AssertEquals('', UTF8Encode(Parts[2]));
  finally
    Regex.Free;
  end;
end;

procedure CompileBroken16;
begin
  TRegex16.Create('[a').Free;
end;

procedure TRegex16TestCase.TestCompileError;
begin
  try
    CompileBroken16;
    Fail('No exception');
  except
    on E : ERegexCompileError do
    begin
      AssertEquals(PCRE2_ERROR_MISSING_SQUARE_BRACKET, E.ErrorCode);
      AssertTrue(Pos('missing terminating ]', E.Message) > 0);
    end;
  end;
end;

{ TRegex32TestCase }

function TRegex32TestCase.U (const AValue : UnicodeString) : UCS4String;
begin
  Result := UnicodeStringToUCS4String(AValue);
end;

function TRegex32TestCase.S (const AValue : UCS4String) : UnicodeString;
begin
  Result := UCS4StringToUnicodeString(AValue);
end;

procedure TRegex32TestCase.TestMatch;
var
  Regex : TRegex32;
  M : TRegex32.TMatch;
begin
  Regex := TRegex32.Create(U('(\d+)-(\d+)'));
  try
    M := Regex.Match(U('tel 12-345'));
    AssertTrue(M.Success);
    AssertEquals('12-345', String(S(M.Value)));
    AssertEquals('345', String(S(M[2])));
    AssertEquals(4, M.StartOffset);
    AssertFalse(Regex.IsMatch(U('tel')));
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestCodePointOffsets;
var
  Regex : TRegex32;
  M : TRegex32.TMatch;
begin
  Regex := TRegex32.Create(U('b'));
  try
    M := Regex.Match(U(WideChar($D834) + WideChar($DD1E) + 'b'));
    AssertEquals(1, M.StartOffset);
    AssertEquals(2, M.EndOffset);
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestUnterminatedSubject;
var
  Regex : TRegex32;
  Subject : UCS4String;
begin
  SetLength(Subject, 2);
  Subject[0] := Ord('a');
  Subject[1] := Ord('b');
  Regex := TRegex32.Create(U('b$'));
  try
    AssertTrue(Regex.IsMatch(Subject));
    AssertEquals('b', String(S(Regex.Match(Subject).Value)));
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestNamed;
var
  Regex : TRegex32;
  Name : UCS4String;
begin
  Regex := TRegex32.Create(U('(?<k>\w+):(?<v>\w+)'));
  try
    AssertEquals('val', String(S(Regex.Match(U('key:val')).Named[U('v')])));
    SetLength(Name, 1);
    Name[0] := Ord('k');
    AssertEquals(1, Regex.GroupIndex(Name));
    AssertEquals(2, Regex.GroupIndex(U('v')));
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestMatches;
var
  Regex : TRegex32;
  M : TRegex32.TMatch;
  Found : String;
begin
  Regex := TRegex32.Create(U('\d'));
  try
    Found := '';
    for M in Regex.Matches(U('1a2b3')) do
      Found := Found + String(S(M.Value));
    AssertEquals('123', Found);
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestReplace;
var
  Regex : TRegex32;
  Result : UCS4String;
begin
  Regex := TRegex32.Create(U('(\w)(\w)'));
  try
    Result := Regex.Replace(U('abcd'), U('$2$1'));
    AssertEquals(5, Length(Result));
    AssertEquals(0, Result[4]);
    AssertEquals('badc', String(S(Result)));
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestReplaceGrowsBuffer;
var
  Regex : TRegex32;
begin
  Regex := TRegex32.Create(U('.'));
  try
    AssertEquals(String(StringOfChar('x', 400)),
      String(S(Regex.Replace(U(StringOfChar('a', 100)), U('xxxx')))));
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestSplit;
var
  Regex : TRegex32;
  Parts : TRegex32.TStringArray;
begin
  Regex := TRegex32.Create(U(','));
  try
    Parts := Regex.Split(U('a,bc,'));
    AssertEquals(3, Length(Parts));
    AssertEquals('a', String(S(Parts[0])));
    AssertEquals('bc', String(S(Parts[1])));
    AssertEquals('', String(S(Parts[2])));
  finally
    Regex.Free;
  end;
end;

procedure TRegex32TestCase.TestEmptyResultTerminated;
var
  Regex : TRegex32;
  M : TRegex32.TMatch;
begin
  Regex := TRegex32.Create(U('(x)?y'));
  try
    M := Regex.Match(U('y'));
    AssertEquals(1, Length(M[1]));
    AssertEquals(0, M[1][0]);
    AssertEquals(1, Length(Regex.Match(U('z')).Value));
  finally
    Regex.Free;
  end;
end;

initialization
  RegisterTest(TRegex8TestCase);
  RegisterTest(TRegex16TestCase);
  RegisterTest(TRegex32TestCase);
end.
