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

program RawBindings;

{ Find all dates in a text with the C API of PCRE2: compile, match in a loop
  with pcre2_next_match and read the groups from the offset vector. }

{$mode objfpc}{$H+}

uses
  SysUtils, libpaspcre2;

const
  Pattern = '(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})';
  Subject = 'Released 2020-12-03, updated 2021-01-15 and 2026-12-15.';

function ErrorText (AErrorCode : Integer) : String;
var
  Buffer : array [0 .. 255] of AnsiChar;
begin
  if pcre2_get_error_message_8(AErrorCode, PPCRE2_UCHAR8(@Buffer[0]),
    Length(Buffer)) < 0 then
    Exit('unknown error ' + IntToStr(AErrorCode));
  Result := String(PAnsiChar(@Buffer[0]));
end;

function Group (AOvector : PPCRE2_SIZE; AIndex : Integer) : String;
begin
  if AOvector[2 * AIndex] = PCRE2_UNSET then
    Exit('');
  Result := Copy(Subject, AOvector[2 * AIndex] + 1,
    AOvector[2 * AIndex + 1] - AOvector[2 * AIndex]);
end;

var
  Code : ppcre2_code_8;
  MatchData : ppcre2_match_data_8;
  ErrorCode, ReturnCode, Day : Integer;
  ErrorOffset, StartOffset : PCRE2_SIZE;
  Options : Cardinal;
  Ovector : PPCRE2_SIZE;

begin
  Code := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar(Pattern)),
    PCRE2_ZERO_TERMINATED, PCRE2_UTF, @ErrorCode, @ErrorOffset, nil);
  if Code = nil then
  begin
    Writeln('Compilation failed at offset ', ErrorOffset, ': ',
      ErrorText(ErrorCode));
    Halt(1);
  end;

  MatchData := pcre2_match_data_create_from_pattern_8(Code, nil);
  try
    Day := pcre2_substring_number_from_name_8(Code,
      PCRE2_SPTR8(PAnsiChar('day')));
    StartOffset := 0;
    Options := 0;
    repeat
      ReturnCode := pcre2_match_8(Code, PCRE2_SPTR8(PAnsiChar(Subject)),
        Length(Subject), StartOffset, Options, MatchData, nil);
      if ReturnCode = PCRE2_ERROR_NOMATCH then
        Break;
      if ReturnCode < 0 then
      begin
        Writeln('Matching error: ', ErrorText(ReturnCode));
        Halt(1);
      end;

      Ovector := pcre2_get_ovector_pointer_8(MatchData);
      Writeln(Format('%-12s at %2d  year %s, month %s, day %s',
        [Group(Ovector, 0), Ovector[0], Group(Ovector, 1), Group(Ovector, 2),
        Group(Ovector, Day)]));
    until pcre2_next_match_8(MatchData, @StartOffset, @Options) = 0;
  finally
    pcre2_match_data_free_8(MatchData);
    pcre2_code_free_8(Code);
  end;
end.
