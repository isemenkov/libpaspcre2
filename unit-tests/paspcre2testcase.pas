unit paspcre2testcase;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
{$ENDIF}

interface

uses
  SysUtils, libpaspcre2, utils.api.cstring, testhelpers
  {$IFDEF FPC}, fpcunit, testregistry{$ELSE}, TestFramework{$ENDIF};

type
  { The README usage example of the raw bindings. }
  TPcre2TestCase = class(TLeakCheckTestCase)
  published
    procedure Test;
  end;

implementation

procedure TPcre2TestCase.Test;
var
  Pattern, Subject : API.CString;
  re : ppcre2_code_8;
  rc : Integer;
  error_buffer : array [0 .. 255] of AnsiChar;
  error_number : Integer;
  error_offset : PCRE2_SIZE;
  ovector : PPCRE2_SIZE;
  match_data : ppcre2_match_data_8;
  substring : AnsiString;
begin
  Pattern := API.CString.Create('(?:\D|^)(5[1-5][0-9]{2}(?:\ |\-|)[0-9]{4}' +
    '(?:\ |\-|)[0-9]{4}(?:\ |\-|)[0-9]{4})(?:\D|$)');
  Subject := API.CString.Create('card: 5111 2222 3333 4444.');
  try
    re := pcre2_compile_8(PCRE2_SPTR8(Pattern.ToPAnsiChar),
      PCRE2_ZERO_TERMINATED, 0, @error_number, @error_offset, nil);
    if re = nil then
    begin
      pcre2_get_error_message_8(error_number, PPCRE2_UCHAR8(@error_buffer[0]),
        Length(error_buffer));
      Fail(Format('PCRE2 compilation failed at offset %d: %s',
        [error_offset, error_buffer]));
    end;

    match_data := pcre2_match_data_create_from_pattern_8(re, nil);
    try
      rc := pcre2_match_8(re, PCRE2_SPTR8(Subject.ToPAnsiChar),
        Subject.Length, 0, 0, match_data, nil);
      AssertEquals(2, rc);

      ovector := pcre2_get_ovector_pointer_8(match_data);
      SetString(substring, Subject.ToPAnsiChar + ovector[2],
        ovector[3] - ovector[2]);
      AssertEquals('5111 2222 3333 4444', String(substring));
    finally
      pcre2_match_data_free_8(match_data);
      pcre2_code_free_8(re);
    end;
  finally
    FreeAndNil(Pattern);
    FreeAndNil(Subject);
  end;
end;

initialization
  RegisterTest(TPcre2TestCase{$IFNDEF FPC}.Suite{$ENDIF});
end.
