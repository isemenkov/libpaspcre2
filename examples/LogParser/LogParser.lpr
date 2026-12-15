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

program LogParser;

{ Parse log lines with named groups, count messages per level and collect the
  request durations. }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cwstring,{$ENDIF} SysUtils, paspcre2;

const
  Log =
    '2026-12-15 07:02:11 INFO  [http] GET /index.html 200 12ms'        + LineEnding +
    '2026-12-15 07:02:12 WARN  [db] slow query 840ms'                  + LineEnding +
    '2026-12-15 07:02:13 INFO  [http] GET /api/users 200 48ms'         + LineEnding +
    'garbage line without a timestamp'                                  + LineEnding +
    '2026-12-15 07:02:15 ERROR [http] POST /api/login 500 3ms'         + LineEnding +
    '2026-12-15 07:02:16 INFO  [http] GET /favicon.ico 404 1ms';

  Levels : array [0 .. 2] of String = ('INFO', 'WARN', 'ERROR');

var
  Line, Duration : TRegex8;
  M : TRegex8.TMatch;
  Counts : array [0 .. 2] of Integer;
  Index, Total, Slowest : Integer;
  Value : Integer;

begin
  Line := TRegex8.Create(
    '^(?<date>\S+) (?<time>\S+) (?<level>[A-Z]+)\s+\[(?<module>\w+)\] ' +
    '(?<message>.*)$', [roUtf, roMultiline]);
  Duration := TRegex8.Create('(\d+)ms$', [roUtf, roJit]);
  try
    FillChar(Counts, SizeOf(Counts), 0);
    Total := 0;
    Slowest := 0;

    for M in Line.Matches(Log) do
    begin
      for Index := Low(Levels) to High(Levels) do
        if M.Named['level'] = Levels[Index] then
          Inc(Counts[Index]);

      Value := StrToIntDef(Duration.Match(M.Named['message'])[1], 0);
      Inc(Total, Value);
      if Value > Slowest then
        Slowest := Value;

      if M.Named['level'] <> 'INFO' then
        Writeln(M.Named['time'], ' ', M.Named['module'], ': ',
          M.Named['message']);
    end;

    Writeln;
    for Index := Low(Levels) to High(Levels) do
      Writeln(Format('%-5s %d', [Levels[Index], Counts[Index]]));
    Writeln('total time ', Total, 'ms, slowest ', Slowest, 'ms');
  finally
    Duration.Free;
    Line.Free;
  end;
end.
