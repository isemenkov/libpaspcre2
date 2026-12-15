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

program Grep;

{ Minimal grep and sed: print the lines of files (or standard input) matching
  a pattern, or print every line with the matches replaced.

  Grep [-i] [-o] [-r REPLACEMENT] PATTERN [FILE...] }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cwstring,{$ENDIF} Classes, SysUtils, paspcre2;

procedure Usage;
begin
  Writeln('Usage: Grep [-i] [-o] [-r REPLACEMENT] PATTERN [FILE...]');
  Writeln('  -i  ignore case');
  Writeln('  -o  print only the matched parts of a line');
  Writeln('  -r  print every line with the matches replaced ($1, ${name})');
  Halt(2);
end;

var
  Options : TRegexOptions;
  OnlyMatching, DoReplace, AnyMatch : Boolean;
  Replacement : UTF8String;
  Regex : TRegex8;
  Files : TStringList;
  ArgIndex, FileIndex : Integer;

procedure ProcessLine (const ALine : UTF8String; const APrefix : String);
var
  M : TRegex8.TMatch;
begin
  if DoReplace then
  begin
    Writeln(APrefix, Regex.Replace(ALine, Replacement));
    Exit;
  end;

  if OnlyMatching then
  begin
    for M in Regex.Matches(ALine) do
      if M.Value <> '' then
      begin
        Writeln(APrefix, M.Value);
        AnyMatch := True;
      end;
  end else if Regex.IsMatch(ALine) then
  begin
    Writeln(APrefix, ALine);
    AnyMatch := True;
  end;
end;

procedure ProcessText (var AInput : Text; const APrefix : String);
var
  Line : String;
begin
  while not Eof(AInput) do
  begin
    Readln(AInput, Line);
    ProcessLine(Line, APrefix);
  end;
end;

procedure ProcessFile (const AFileName : String; const APrefix : String);
var
  Input : Text;
begin
  AssignFile(Input, AFileName);
  {$I-}
  Reset(Input);
  {$I+}
  if IOResult <> 0 then
  begin
    Writeln(StdErr, 'Grep: cannot open ', AFileName);
    Exit;
  end;
  try
    ProcessText(Input, APrefix);
  finally
    CloseFile(Input);
  end;
end;

begin
  Options := [roUtf, roUcp, roMatchInvalidUtf, roJit];
  OnlyMatching := False;
  DoReplace := False;
  AnyMatch := False;
  Replacement := '';

  ArgIndex := 1;
  while (ArgIndex <= ParamCount) and (Copy(ParamStr(ArgIndex), 1, 1) = '-') do
  begin
    if ParamStr(ArgIndex) = '-i' then
      Include(Options, roCaseless)
    else if ParamStr(ArgIndex) = '-o' then
      OnlyMatching := True
    else if (ParamStr(ArgIndex) = '-r') and (ArgIndex < ParamCount) then
    begin
      DoReplace := True;
      Inc(ArgIndex);
      Replacement := ParamStr(ArgIndex);
    end else
      Usage;
    Inc(ArgIndex);
  end;
  if ArgIndex > ParamCount then
    Usage;

  try
    Regex := TRegex8.Create(ParamStr(ArgIndex), Options);
  except
    on E : ERegexCompileError do
    begin
      Writeln(StdErr, 'Grep: ', E.Message);
      Halt(2);
    end;
  end;

  Files := TStringList.Create;
  try
    for FileIndex := ArgIndex + 1 to ParamCount do
      Files.Add(ParamStr(FileIndex));

    try
      if Files.Count = 0 then
        ProcessText(Input, '')
      else
        for FileIndex := 0 to Files.Count - 1 do
          if Files.Count > 1 then
            ProcessFile(Files[FileIndex], Files[FileIndex] + ':')
          else
            ProcessFile(Files[FileIndex], '');
    except
      on E : ERegexMatchError do
      begin
        Writeln(StdErr, 'Grep: ', E.Message);
        Halt(2);
      end;
    end;
  finally
    Files.Free;
    Regex.Free;
  end;

  if not (AnyMatch or DoReplace) then
    ExitCode := 1;
end.
