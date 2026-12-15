unit testcase_bindings;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, fpcunit, testregistry, testhelpers, libpaspcre2;

type
  TBindingsTestCase = class(TLeakCheckTestCase)
  private
    FCode : ppcre2_code_8;
    FMatchData : ppcre2_match_data_8;

    procedure Compile (const APattern : AnsiString; AOptions : Cardinal = 0);
    function Match (const ASubject : AnsiString; AStartOffset : PCRE2_SIZE = 0;
      AOptions : Cardinal = 0) : Integer;
    function Ovector (AIndex : Integer) : PCRE2_SIZE;
  protected
    procedure TearDown; override;
  published
    procedure TestTypeSizes;
    procedure TestStructSizes;
    procedure TestVersion;
    procedure TestZeroTerminatedPattern;
    procedure TestCompileError;
    procedure TestUnsetGroupOffset;
    procedure TestMatchDataSizes;
    procedure TestCallout;
    procedure TestCalloutEnumerate;
    procedure TestCustomAllocator;
    procedure TestCompileRecursionGuard;
    procedure TestSubstitute;
    procedure TestSubstituteOverflowLength;
    procedure TestSubstituteCallout;
    procedure TestSubstituteCaseCallout;
    procedure TestSubstringFunctions;
    procedure TestSubstringList;
    procedure TestNameTable;
    procedure TestMatchLimit;
    procedure TestNextMatch;
    procedure TestSerialize;
    procedure TestJit;
    procedure TestPatternConvert;
    procedure TestCompileContext;
    procedure TestDfaMatch;
    procedure TestMakeTables;
    procedure Test16BitLibrary;
    procedure Test32BitLibrary;
  end;

implementation

type
  TAllocCounter = record
    Allocs : Integer;
    Frees : Integer;
  end;
  PAllocCounter = ^TAllocCounter;

  TCalloutLog = record
    Count : Integer;
    Numbers : String;
    Strings : String;
  end;
  PCalloutLog = ^TCalloutLog;

function CountingMalloc (size : PCRE2_SIZE; memory_data : Pointer) : Pointer;
  cdecl;
begin
  Inc(PAllocCounter(memory_data)^.Allocs);
  Result := GetMem(size);
end;

procedure CountingFree (ptr : Pointer; memory_data : Pointer); cdecl;
begin
  if ptr <> nil then
  begin
    Inc(PAllocCounter(memory_data)^.Frees);
    FreeMem(ptr);
  end;
end;

function GuardCallback (depth : Cardinal; user_data : Pointer) : Integer;
  cdecl;
begin
  if depth > PCardinal(user_data)^ then
    PCardinal(user_data)^ := depth;
  Result := Ord(depth > 3);
end;

function CalloutCallback (block : ppcre2_callout_block_8;
  callout_data : Pointer) : Integer; cdecl;
var
  Log : PCalloutLog;
  Text : AnsiString;
begin
  Log := PCalloutLog(callout_data);
  Inc(Log^.Count);
  Log^.Numbers := Log^.Numbers + IntToStr(block^.callout_number) + ',';
  if block^.callout_string <> nil then
  begin
    SetString(Text, PAnsiChar(block^.callout_string),
      block^.callout_string_length);
    Log^.Strings := Log^.Strings + String(Text) + ',';
  end;
  Result := 0;
end;

function EnumerateCallback (block : ppcre2_callout_enumerate_block_8;
  callout_data : Pointer) : Integer; cdecl;
var
  Log : PCalloutLog;
begin
  Log := PCalloutLog(callout_data);
  Inc(Log^.Count);
  Log^.Numbers := Log^.Numbers + IntToStr(block^.callout_number) + ',';
  Result := 0;
end;

function SubstituteCallout (block : ppcre2_substitute_callout_block_8;
  callout_data : Pointer) : Integer; cdecl;
begin
  Inc(PInteger(callout_data)^);
  if block^.subscount = 2 then
    Result := 1
  else
    Result := 0;
end;

function UpperCaseCallout (input : PCRE2_SPTR8; input_length : PCRE2_SIZE;
  output : PPCRE2_UCHAR8; output_capacity : PCRE2_SIZE; to_case : Integer;
  callout_data : Pointer) : PCRE2_SIZE; cdecl;
var
  Index : PCRE2_SIZE;
begin
  Inc(PInteger(callout_data)^);
  if output_capacity >= input_length then
    for Index := 0 to input_length - 1 do
      output[Index] := PCRE2_UCHAR8(Ord(UpCase(AnsiChar(input[Index]))));
  Result := input_length;
end;

function JitStackCallback (callback_data : Pointer) : ppcre2_jit_stack_8;
  cdecl;
begin
  Result := ppcre2_jit_stack_8(callback_data);
end;

procedure TBindingsTestCase.Compile (const APattern : AnsiString;
  AOptions : Cardinal);
var
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  FCode := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar(APattern)), Length(APattern),
    AOptions, @ErrorCode, @ErrorOffset, nil);
  AssertTrue('compile ' + String(APattern), FCode <> nil);
  FMatchData := pcre2_match_data_create_from_pattern_8(FCode, nil);
  AssertTrue(FMatchData <> nil);
end;

function TBindingsTestCase.Match (const ASubject : AnsiString;
  AStartOffset : PCRE2_SIZE; AOptions : Cardinal) : Integer;
begin
  Result := pcre2_match_8(FCode, PCRE2_SPTR8(PAnsiChar(ASubject)),
    Length(ASubject), AStartOffset, AOptions, FMatchData, nil);
end;

function TBindingsTestCase.Ovector (AIndex : Integer) : PCRE2_SIZE;
begin
  Result := pcre2_get_ovector_pointer_8(FMatchData)[AIndex];
end;

procedure TBindingsTestCase.TearDown;
begin
  if FMatchData <> nil then
    pcre2_match_data_free_8(FMatchData);
  if FCode <> nil then
    pcre2_code_free_8(FCode);
  FMatchData := nil;
  FCode := nil;
  inherited TearDown;
end;

procedure TBindingsTestCase.TestTypeSizes;
begin
  AssertEquals(SizeOf(Pointer), SizeOf(PCRE2_SIZE));
  AssertEquals(1, SizeOf(PCRE2_UCHAR8));
  AssertEquals(2, SizeOf(PCRE2_UCHAR16));
  AssertEquals(4, SizeOf(PCRE2_UCHAR32));
  AssertTrue(PCRE2_ZERO_TERMINATED = not PCRE2_SIZE(0));
  AssertTrue(PCRE2_UNSET = not PCRE2_SIZE(0));
  AssertEquals(SizeOf(Pointer), SizeOf(pcre2_callout_function_callback_8));
  AssertEquals(SizeOf(Pointer), SizeOf(pcre2_private_malloc_callback));
  AssertEquals(SizeOf(Pointer), SizeOf(pcre2_jit_callback_8));
end;

procedure TBindingsTestCase.TestStructSizes;
begin
  {$IFDEF CPU64}
  AssertEquals(112, SizeOf(pcre2_callout_block_8));
  AssertEquals(56, SizeOf(pcre2_callout_enumerate_block_8));
  AssertEquals(56, SizeOf(pcre2_substitute_callout_block_8));
  {$ELSE}
  AssertEquals(64, SizeOf(pcre2_callout_block_8));
  AssertEquals(28, SizeOf(pcre2_callout_enumerate_block_8));
  AssertEquals(32, SizeOf(pcre2_substitute_callout_block_8));
  {$ENDIF}
  AssertEquals(SizeOf(pcre2_callout_block_8), SizeOf(pcre2_callout_block_16));
  AssertEquals(SizeOf(pcre2_callout_block_8), SizeOf(pcre2_callout_block_32));
end;

procedure TBindingsTestCase.TestVersion;
var
  Buffer : array [0 .. 63] of AnsiChar;
  Len, Major, Minor : Integer;
  Version : String;
  Unicode : Cardinal;
begin
  Len := pcre2_config_8(PCRE2_CONFIG_VERSION, nil);
  AssertTrue(Len > 0);
  AssertTrue(Len <= Length(Buffer));
  AssertEquals(Len, pcre2_config_8(PCRE2_CONFIG_VERSION, @Buffer[0]));
  Version := String(PAnsiChar(@Buffer[0]));
  Major := StrToInt(Copy(Version, 1, Pos('.', Version) - 1));
  Minor := StrToInt(Copy(Version, Pos('.', Version) + 1, 2));
  AssertEquals(PCRE2_MAJOR, Major);
  AssertTrue('PCRE2 ' + Version + ' is older than the headers',
    Minor >= PCRE2_MINOR);

  Unicode := 0;
  AssertEquals(0, pcre2_config_8(PCRE2_CONFIG_UNICODE, @Unicode));
  AssertEquals(1, Integer(Unicode));
end;

procedure TBindingsTestCase.TestZeroTerminatedPattern;
var
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  FCode := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('b+')), PCRE2_ZERO_TERMINATED,
    0, @ErrorCode, @ErrorOffset, nil);
  AssertTrue(FCode <> nil);
  FMatchData := pcre2_match_data_create_from_pattern_8(FCode, nil);
  AssertEquals(1, Match('abbbc'));
  AssertEquals(1, Ovector(0));
  AssertEquals(4, Ovector(1));
end;

procedure TBindingsTestCase.TestCompileError;
var
  ErrorCode, Len : Integer;
  ErrorOffset : PCRE2_SIZE;
  Buffer : array [0 .. 255] of AnsiChar;
begin
  ErrorCode := 0;
  ErrorOffset := 0;
  FCode := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('ab(c')), 4, 0, @ErrorCode,
    @ErrorOffset, nil);
  AssertTrue(FCode = nil);
  AssertEquals(PCRE2_ERROR_MISSING_CLOSING_PARENTHESIS, ErrorCode);
  AssertEquals(4, ErrorOffset);
  Len := pcre2_get_error_message_8(ErrorCode, PPCRE2_UCHAR8(@Buffer[0]),
    Length(Buffer));
  AssertEquals('missing closing parenthesis', String(PAnsiChar(@Buffer[0])));
  AssertEquals(Length('missing closing parenthesis'), Len);

  AssertEquals(PCRE2_ERROR_NOMEMORY, pcre2_get_error_message_8(ErrorCode,
    PPCRE2_UCHAR8(@Buffer[0]), 4));
  AssertEquals(PCRE2_ERROR_BADDATA, pcre2_get_error_message_8(12345,
    PPCRE2_UCHAR8(@Buffer[0]), Length(Buffer)));
end;

procedure TBindingsTestCase.TestUnsetGroupOffset;
begin
  Compile('(a)|(b)');
  AssertEquals(3, Match('b'));
  AssertTrue(Ovector(2) = PCRE2_UNSET);
  AssertTrue(Ovector(3) = PCRE2_UNSET);
  AssertEquals(0, Ovector(4));
  AssertEquals(1, Ovector(5));
  AssertEquals(3, Integer(pcre2_get_ovector_count_8(FMatchData)));
end;

procedure TBindingsTestCase.TestMatchDataSizes;
var
  MatchData : ppcre2_match_data_8;
begin
  Compile('(a+)+$');
  AssertEquals(PCRE2_ERROR_NOMATCH, Match(StringOfChar('a', 20) + 'b'));
  AssertTrue(pcre2_get_match_data_size_8(FMatchData) > 0);
  AssertTrue(pcre2_get_match_data_heapframes_size_8(FMatchData) > 0);

  MatchData := pcre2_match_data_create_8(5, nil);
  AssertEquals(5, Integer(pcre2_get_ovector_count_8(MatchData)));
  pcre2_match_data_free_8(MatchData);
end;

procedure TBindingsTestCase.TestCallout;
var
  Context : ppcre2_match_context_8;
  Log : TCalloutLog;
begin
  Log := Default(TCalloutLog);
  Compile('a(?C7)b(?C"tag")c');
  Context := pcre2_match_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_callout_8(Context, @CalloutCallback, @Log));
    AssertEquals(1, pcre2_match_8(FCode, PCRE2_SPTR8(PAnsiChar('xabc')), 4, 0,
      0, FMatchData, Context));
    AssertEquals(2, Log.Count);
    AssertEquals('7,0,', Log.Numbers);
    AssertEquals('tag,', Log.Strings);
  finally
    pcre2_match_context_free_8(Context);
  end;
end;

procedure TBindingsTestCase.TestCalloutEnumerate;
var
  Log : TCalloutLog;
begin
  Log := Default(TCalloutLog);
  Compile('(?C1)a(?C2)b(?C"s")');
  AssertEquals(0, pcre2_callout_enumerate_8(FCode, @EnumerateCallback, @Log));
  AssertEquals(3, Log.Count);
  AssertEquals('1,2,0,', Log.Numbers);
end;

procedure TBindingsTestCase.TestCustomAllocator;
var
  Counter : TAllocCounter;
  General : ppcre2_general_context_8;
  CompileContext : ppcre2_compile_context_8;
  Code : ppcre2_code_8;
  MatchData : ppcre2_match_data_8;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  Counter := Default(TAllocCounter);
  General := pcre2_general_context_create_8(@CountingMalloc, @CountingFree,
    @Counter);
  AssertTrue(General <> nil);
  CompileContext := pcre2_compile_context_create_8(General);
  Code := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('(x+)y')),
    PCRE2_ZERO_TERMINATED, 0, @ErrorCode, @ErrorOffset, CompileContext);
  AssertTrue(Code <> nil);
  MatchData := pcre2_match_data_create_from_pattern_8(Code, General);
  AssertEquals(2, pcre2_match_8(Code, PCRE2_SPTR8(PAnsiChar('axxy')), 4, 0, 0,
    MatchData, nil));
  pcre2_match_data_free_8(MatchData);
  pcre2_code_free_8(Code);
  pcre2_compile_context_free_8(CompileContext);
  AssertTrue(Counter.Allocs >= 3);
  AssertEquals(Counter.Allocs - 1, Counter.Frees);
  pcre2_general_context_free_8(General);
  AssertEquals(Counter.Allocs, Counter.Frees);
end;

procedure TBindingsTestCase.TestCompileRecursionGuard;
var
  Context : ppcre2_compile_context_8;
  MaxDepth : Cardinal;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  MaxDepth := 0;
  Context := pcre2_compile_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_compile_recursion_guard_8(Context,
      @GuardCallback, @MaxDepth));
    FCode := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('((((((a))))))')),
      PCRE2_ZERO_TERMINATED, 0, @ErrorCode, @ErrorOffset, Context);
    AssertTrue(FCode = nil);
    AssertEquals(PCRE2_ERROR_PARENTHESES_STACK_CHECK, ErrorCode);
    AssertTrue(MaxDepth > 3);
  finally
    pcre2_compile_context_free_8(Context);
  end;
end;

procedure TBindingsTestCase.TestSubstitute;
var
  Buffer : array [0 .. 63] of AnsiChar;
  OutLength : PCRE2_SIZE;
begin
  Compile('(\w+)@(\w+)');
  OutLength := Length(Buffer);
  AssertEquals(2, pcre2_substitute_8(FCode, PCRE2_SPTR8(PAnsiChar(
    'a@b, c@d')), PCRE2_ZERO_TERMINATED, 0, PCRE2_SUBSTITUTE_GLOBAL,
    FMatchData, nil, PCRE2_SPTR8(PAnsiChar('$2 at $1')),
    PCRE2_ZERO_TERMINATED, PPCRE2_UCHAR8(@Buffer[0]), @OutLength));
  AssertEquals('b at a, d at c', String(PAnsiChar(@Buffer[0])));
  AssertEquals(Length('b at a, d at c'), OutLength);
end;

procedure TBindingsTestCase.TestSubstituteOverflowLength;
var
  Buffer : array [0 .. 3] of AnsiChar;
  OutLength : PCRE2_SIZE;
begin
  Compile('o');
  OutLength := Length(Buffer);
  AssertEquals(PCRE2_ERROR_NOMEMORY, pcre2_substitute_8(FCode,
    PCRE2_SPTR8(PAnsiChar('foo boo')), 7, 0, PCRE2_SUBSTITUTE_GLOBAL or
    PCRE2_SUBSTITUTE_OVERFLOW_LENGTH, FMatchData, nil,
    PCRE2_SPTR8(PAnsiChar('00')), 2, PPCRE2_UCHAR8(@Buffer[0]), @OutLength));
  AssertEquals(Length('f0000 b0000') + 1, OutLength);
end;

procedure TBindingsTestCase.TestSubstituteCallout;
var
  Context : ppcre2_match_context_8;
  Buffer : array [0 .. 63] of AnsiChar;
  OutLength : PCRE2_SIZE;
  Calls : Integer;
begin
  Calls := 0;
  Compile('x');
  Context := pcre2_match_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_substitute_callout_8(Context,
      @SubstituteCallout, @Calls));
    OutLength := Length(Buffer);
    AssertEquals(3, pcre2_substitute_8(FCode, PCRE2_SPTR8(PAnsiChar('xxx')), 3,
      0, PCRE2_SUBSTITUTE_GLOBAL, FMatchData, Context,
      PCRE2_SPTR8(PAnsiChar('Y')), 1, PPCRE2_UCHAR8(@Buffer[0]), @OutLength));
    AssertEquals('YxY', String(PAnsiChar(@Buffer[0])));
    AssertEquals(3, Calls);
  finally
    pcre2_match_context_free_8(Context);
  end;
end;

procedure TBindingsTestCase.TestSubstituteCaseCallout;
var
  Context : ppcre2_match_context_8;
  Buffer : array [0 .. 63] of AnsiChar;
  OutLength : PCRE2_SIZE;
  Calls : Integer;
begin
  Calls := 0;
  Compile('(\w+)');
  Context := pcre2_match_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_substitute_case_callout_8(Context,
      @UpperCaseCallout, @Calls));
    OutLength := Length(Buffer);
    AssertEquals(1, pcre2_substitute_8(FCode, PCRE2_SPTR8(PAnsiChar('abc')), 3,
      0, PCRE2_SUBSTITUTE_EXTENDED, FMatchData, Context,
      PCRE2_SPTR8(PAnsiChar('\U$1')), 4, PPCRE2_UCHAR8(@Buffer[0]),
      @OutLength));
    AssertEquals('ABC', String(PAnsiChar(@Buffer[0])));
    AssertTrue(Calls > 0);
  finally
    pcre2_match_context_free_8(Context);
  end;
end;

procedure TBindingsTestCase.TestSubstringFunctions;
var
  Buffer : array [0 .. 15] of AnsiChar;
  BufferPtr : PPCRE2_UCHAR8;
  Len : PCRE2_SIZE;
begin
  Compile('(?<year>\d{4})-(?<month>\d\d)');
  AssertEquals(3, Match('on 2024-05-17'));

  AssertEquals(0, pcre2_substring_length_bynumber_8(FMatchData, 1, @Len));
  AssertEquals(4, Len);
  AssertEquals(0, pcre2_substring_length_byname_8(FMatchData,
    PCRE2_SPTR8(PAnsiChar('month')), @Len));
  AssertEquals(2, Len);

  Len := Length(Buffer);
  AssertEquals(0, pcre2_substring_copy_byname_8(FMatchData,
    PCRE2_SPTR8(PAnsiChar('year')), PPCRE2_UCHAR8(@Buffer[0]), @Len));
  AssertEquals('2024', String(PAnsiChar(@Buffer[0])));

  Len := 2;
  AssertEquals(PCRE2_ERROR_NOMEMORY, pcre2_substring_copy_bynumber_8(
    FMatchData, 1, PPCRE2_UCHAR8(@Buffer[0]), @Len));

  BufferPtr := nil;
  AssertEquals(0, pcre2_substring_get_bynumber_8(FMatchData, 2, @BufferPtr,
    @Len));
  AssertEquals('05', String(PAnsiChar(BufferPtr)));
  pcre2_substring_free_8(BufferPtr);

  AssertEquals(0, pcre2_substring_get_byname_8(FMatchData,
    PCRE2_SPTR8(PAnsiChar('year')), @BufferPtr, @Len));
  AssertEquals('2024', String(PAnsiChar(BufferPtr)));
  pcre2_substring_free_8(BufferPtr);

  AssertEquals(PCRE2_ERROR_NOSUBSTRING, pcre2_substring_get_byname_8(
    FMatchData, PCRE2_SPTR8(PAnsiChar('day')), @BufferPtr, @Len));
  AssertEquals(2, pcre2_substring_number_from_name_8(FCode,
    PCRE2_SPTR8(PAnsiChar('month'))));
end;

procedure TBindingsTestCase.TestSubstringList;
var
  List : PPPCRE2_UCHAR8;
  Lengths : PPCRE2_SIZE;
begin
  Compile('(a)(b)?(c)');
  AssertEquals(4, Match('xac'));
  List := nil;
  Lengths := nil;
  AssertEquals(0, pcre2_substring_list_get_8(FMatchData, @List, @Lengths));
  AssertEquals('ac', String(PAnsiChar(List[0])));
  AssertEquals('a', String(PAnsiChar(List[1])));
  AssertEquals('', String(PAnsiChar(List[2])));
  AssertEquals('c', String(PAnsiChar(List[3])));
  AssertTrue(List[4] = nil);
  AssertEquals(2, Lengths[0]);
  AssertEquals(0, Lengths[2]);
  pcre2_substring_list_free_8(List);
end;

procedure TBindingsTestCase.TestNameTable;
var
  NameCount, EntrySize : Cardinal;
  Table : PByte;
  First, Last : PCRE2_SPTR8;
begin
  Compile('(?<b>x)(?<a>y)(?<b>z)?', PCRE2_DUPNAMES);
  AssertEquals(0, pcre2_pattern_info_8(FCode, PCRE2_INFO_NAMECOUNT,
    @NameCount));
  AssertEquals(3, Integer(NameCount));
  AssertEquals(0, pcre2_pattern_info_8(FCode, PCRE2_INFO_NAMEENTRYSIZE,
    @EntrySize));
  AssertEquals(4, Integer(EntrySize));
  AssertEquals(0, pcre2_pattern_info_8(FCode, PCRE2_INFO_NAMETABLE, @Table));
  AssertEquals(2, Table[1]);
  AssertEquals('a', String(PAnsiChar(Table + 2)));

  AssertEquals(PCRE2_ERROR_NOUNIQUESUBSTRING,
    pcre2_substring_number_from_name_8(FCode, PCRE2_SPTR8(PAnsiChar('b'))));
  AssertEquals(Integer(EntrySize), pcre2_substring_nametable_scan_8(FCode,
    PCRE2_SPTR8(PAnsiChar('b')), @First, @Last));
  AssertEquals(1, PByte(First)[1]);
  AssertEquals(3, PByte(Last)[1]);
end;

procedure TBindingsTestCase.TestMatchLimit;
var
  Context : ppcre2_match_context_8;
begin
  Compile('(a+)+$');
  Context := pcre2_match_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_match_limit_8(Context, 1000));
    AssertEquals(PCRE2_ERROR_MATCHLIMIT, pcre2_match_8(FCode, PCRE2_SPTR8(
      PAnsiChar(StringOfChar('a', 30) + 'b')), 31, 0, PCRE2_NO_JIT,
      FMatchData, Context));
    AssertEquals(0, pcre2_set_depth_limit_8(Context, 1));
    AssertEquals(0, pcre2_set_heap_limit_8(Context, 1));
    AssertEquals(0, pcre2_set_offset_limit_8(Context, 10));
  finally
    pcre2_match_context_free_8(Context);
  end;
end;

procedure TBindingsTestCase.TestNextMatch;
var
  Subject, Found : AnsiString;
  StartOffset : PCRE2_SIZE;
  Options : Cardinal;
  Steps : Integer;
begin
  Compile('a*');
  Subject := 'baac';
  StartOffset := 0;
  Options := 0;
  Found := '';
  Steps := 0;
  repeat
    Inc(Steps);
    if Match(Subject, StartOffset, Options) < 0 then
      Break;
    Found := Found + '[' + Copy(Subject, Ovector(0) + 1, Ovector(1) -
      Ovector(0)) + ']';
  until (pcre2_next_match_8(FMatchData, @StartOffset, @Options) = 0) or
    (Steps > 20);
  AssertEquals('[][aa][][]', String(Found));
end;

procedure TBindingsTestCase.TestSerialize;
var
  Codes : array [0 .. 1] of ppcre2_code_8;
  Decoded : array [0 .. 1] of ppcre2_code_8;
  Bytes : PByte;
  Size : PCRE2_SIZE;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
  MatchData : ppcre2_match_data_8;
begin
  Codes[0] := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('ab+')),
    PCRE2_ZERO_TERMINATED, 0, @ErrorCode, @ErrorOffset, nil);
  Codes[1] := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('c\d')),
    PCRE2_ZERO_TERMINATED, 0, @ErrorCode, @ErrorOffset, nil);
  try
    Bytes := nil;
    AssertEquals(2, pcre2_serialize_encode_8(@Codes[0], 2, @Bytes, @Size,
      nil));
    AssertTrue(Size > 0);
    AssertEquals(2, pcre2_serialize_get_number_of_codes_8(Bytes));
    AssertEquals(2, pcre2_serialize_decode_8(@Decoded[0], 2, Bytes, nil));
    pcre2_serialize_free_8(Bytes);

    MatchData := pcre2_match_data_create_8(1, nil);
    AssertEquals(1, pcre2_match_8(Decoded[1], PCRE2_SPTR8(PAnsiChar('xc7')), 3,
      0, 0, MatchData, nil));
    pcre2_match_data_free_8(MatchData);
    pcre2_code_free_8(Decoded[0]);
    pcre2_code_free_8(Decoded[1]);
  finally
    pcre2_code_free_8(Codes[0]);
    pcre2_code_free_8(Codes[1]);
  end;
end;

procedure TBindingsTestCase.TestJit;
var
  JitAvailable : Cardinal;
  JitSize : PCRE2_SIZE;
  Stack : ppcre2_jit_stack_8;
  Context : ppcre2_match_context_8;
begin
  JitAvailable := 0;
  pcre2_config_8(PCRE2_CONFIG_JIT, @JitAvailable);
  Compile('(\d+)-(\d+)');
  if JitAvailable = 0 then
  begin
    AssertEquals(PCRE2_ERROR_JIT_BADOPTION, pcre2_jit_compile_8(FCode,
      PCRE2_JIT_COMPLETE));
    Exit;
  end;

  AssertEquals(0, pcre2_jit_compile_8(FCode, PCRE2_JIT_COMPLETE));
  AssertEquals(0, pcre2_pattern_info_8(FCode, PCRE2_INFO_JITSIZE, @JitSize));
  AssertTrue(JitSize > 0);

  Stack := pcre2_jit_stack_create_8(32 * 1024, 512 * 1024, nil);
  Context := pcre2_match_context_create_8(nil);
  try
    pcre2_jit_stack_assign_8(Context, @JitStackCallback, Stack);
    AssertEquals(3, pcre2_jit_match_8(FCode, PCRE2_SPTR8(PAnsiChar('x12-345')),
      7, 0, 0, FMatchData, Context));
    AssertEquals(4, Ovector(4));
    AssertEquals(7, Ovector(5));
  finally
    pcre2_match_context_free_8(Context);
    pcre2_jit_stack_free_8(Stack);
  end;
  pcre2_jit_free_unused_memory_8(nil);
end;

procedure TBindingsTestCase.TestPatternConvert;
var
  Buffer : PPCRE2_UCHAR8;
  Len : PCRE2_SIZE;
  Context : ppcre2_convert_context_8;
begin
  Buffer := nil;
  Context := pcre2_convert_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_glob_separator_8(Context, Ord('/')));
    AssertEquals(0, pcre2_pattern_convert_8(PCRE2_SPTR8(PAnsiChar('*.pas')),
      PCRE2_ZERO_TERMINATED, PCRE2_CONVERT_GLOB, @Buffer, @Len, Context));
  finally
    pcre2_convert_context_free_8(Context);
  end;
  AssertTrue(Len > 0);
  FCode := pcre2_compile_8(PCRE2_SPTR8(Buffer), Len, 0, nil, nil, nil);
  pcre2_converted_pattern_free_8(Buffer);
end;

procedure TBindingsTestCase.TestCompileContext;
var
  Context, Copied : ppcre2_compile_context_8;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  Context := pcre2_compile_context_create_8(nil);
  try
    AssertEquals(0, pcre2_set_newline_8(Context, PCRE2_NEWLINE_CRLF));
    AssertEquals(0, pcre2_set_bsr_8(Context, PCRE2_BSR_ANYCRLF));
    AssertEquals(0, pcre2_set_parens_nest_limit_8(Context, 10));
    AssertEquals(0, pcre2_set_max_pattern_length_8(Context, 100));
    AssertEquals(0, pcre2_set_max_pattern_compiled_length_8(Context, 100000));
    AssertEquals(0, pcre2_set_max_varlookbehind_8(Context, 50));
    AssertEquals(0, pcre2_set_optimize_8(Context, PCRE2_OPTIMIZATION_FULL));
    AssertEquals(0, pcre2_set_compile_extra_options_8(Context,
      PCRE2_EXTRA_MATCH_WORD));
    Copied := pcre2_compile_context_copy_8(Context);
    FCode := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('cat')),
      PCRE2_ZERO_TERMINATED, 0, @ErrorCode, @ErrorOffset, Copied);
    pcre2_compile_context_free_8(Copied);
    FMatchData := pcre2_match_data_create_from_pattern_8(FCode, nil);
    AssertEquals(PCRE2_ERROR_NOMATCH, Match('concatenate'));
    AssertEquals(1, Match('a cat.'));

    AssertEquals(0, pcre2_set_max_pattern_length_8(Context, 3));
    AssertTrue(pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('abcd')), 4, 0,
      @ErrorCode, @ErrorOffset, Context) = nil);
    AssertEquals(PCRE2_ERROR_PATTERN_STRING_TOO_LONG, ErrorCode);
  finally
    pcre2_compile_context_free_8(Context);
  end;
end;

procedure TBindingsTestCase.TestDfaMatch;
var
  Workspace : array [0 .. 99] of Integer;
begin
  Compile('a+', PCRE2_NO_AUTO_POSSESS);
  pcre2_match_data_free_8(FMatchData);
  FMatchData := pcre2_match_data_create_8(3, nil);
  AssertEquals(3, pcre2_dfa_match_8(FCode, PCRE2_SPTR8(PAnsiChar('aaa')), 3,
    0, 0, FMatchData, nil, @Workspace[0], Length(Workspace)));
  AssertEquals(3, Ovector(1));
  AssertEquals(2, Ovector(3));
end;

procedure TBindingsTestCase.TestMakeTables;
var
  Tables : PByte;
  Length : PCRE2_SIZE;
  Context : ppcre2_compile_context_8;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
begin
  pcre2_config_8(PCRE2_CONFIG_TABLES_LENGTH, @Length);
  AssertTrue(Length > 0);
  Tables := pcre2_maketables_8(nil);
  AssertTrue(Tables <> nil);
  Context := pcre2_compile_context_create_8(nil);
  AssertEquals(0, pcre2_set_character_tables_8(Context, Tables));
  FCode := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('\w')), 2, 0, @ErrorCode,
    @ErrorOffset, Context);
  pcre2_compile_context_free_8(Context);
  AssertTrue(FCode <> nil);
  pcre2_code_free_8(FCode);
  FCode := nil;
  pcre2_maketables_free_8(nil, Tables);
end;

procedure TBindingsTestCase.Test16BitLibrary;
var
  Code : ppcre2_code_16;
  MatchData : ppcre2_match_data_16;
  Subject : UnicodeString;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
  Ovec : PPCRE2_SIZE;
begin
  Subject := 'x' + WideChar($00FC) + WideChar($D834) + WideChar($DD1E) + 'y';
  Code := pcre2_compile_16(PCRE2_SPTR16(PUnicodeChar(UnicodeString('.(.)y'))),
    PCRE2_ZERO_TERMINATED, PCRE2_UTF, @ErrorCode, @ErrorOffset, nil);
  AssertTrue(Code <> nil);
  MatchData := pcre2_match_data_create_from_pattern_16(Code, nil);
  try
    AssertEquals(2, pcre2_match_16(Code, PCRE2_SPTR16(PUnicodeChar(Subject)),
      Length(Subject), 0, 0, MatchData, nil));
    Ovec := pcre2_get_ovector_pointer_16(MatchData);
    AssertEquals(1, Ovec[0]);
    AssertEquals(2, Ovec[2]);
    AssertEquals(4, Ovec[3]);
  finally
    pcre2_match_data_free_16(MatchData);
    pcre2_code_free_16(Code);
  end;
end;

procedure TBindingsTestCase.Test32BitLibrary;
var
  Code : ppcre2_code_32;
  MatchData : ppcre2_match_data_32;
  Pattern, Subject : array [0 .. 4] of PCRE2_UCHAR32;
  ErrorCode : Integer;
  ErrorOffset : PCRE2_SIZE;
  Ovec : PPCRE2_SIZE;
begin
  Pattern[0] := Ord('\');
  Pattern[1] := Ord('x');
  Pattern[2] := Ord('{');
  Pattern[3] := 0;
  Code := pcre2_compile_32(@Pattern[0], 3, 0, @ErrorCode, @ErrorOffset, nil);
  AssertTrue(Code = nil);
  AssertEquals(PCRE2_ERROR_MISSING_OCTAL_OR_HEX_DIGITS, ErrorCode);

  Pattern[0] := $1D11E;
  Pattern[1] := Ord('+');
  Code := pcre2_compile_32(@Pattern[0], 2, PCRE2_UTF, @ErrorCode,
    @ErrorOffset, nil);
  AssertTrue(Code <> nil);
  Subject[0] := Ord('a');
  Subject[1] := $1D11E;
  Subject[2] := $1D11E;
  Subject[3] := Ord('b');
  MatchData := pcre2_match_data_create_from_pattern_32(Code, nil);
  try
    AssertEquals(1, pcre2_match_32(Code, @Subject[0], 4, 0, 0, MatchData,
      nil));
    Ovec := pcre2_get_ovector_pointer_32(MatchData);
    AssertEquals(1, Ovec[0]);
    AssertEquals(3, Ovec[1]);
  finally
    pcre2_match_data_free_32(MatchData);
    pcre2_code_free_32(Code);
  end;
end;

initialization
  RegisterTest(TBindingsTestCase);
end.
