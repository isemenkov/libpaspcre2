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

program Unicode;

{ The same Unicode text matched with the 8, 16 and 32 bit libraries. Offsets
  count bytes, UTF-16 code units and code points. }

{$mode objfpc}{$H+}
{$codepage utf8}

uses
  {$IFDEF UNIX}cwstring,{$ENDIF} SysUtils, paspcre2;

const
  Text = 'Київ, München, Αθήνα and 東京 🎵';
  WordPattern = '\p{L}+';

var
  Regex8 : TRegex8;
  Regex16 : TRegex16;
  Regex32 : TRegex32;
  M8 : TRegex8.TMatch;
  M16 : TRegex16.TMatch;
  M32 : TRegex32.TMatch;
  Script : TRegex8;
  Text16 : UnicodeString;

begin
  Text16 := UTF8Decode(Text);

  Writeln('bytes  utf-16  code points  word');
  Regex8 := TRegex8.Create(WordPattern, [roUtf, roUcp]);
  Regex16 := TRegex16.Create(WordPattern, [roUtf, roUcp]);
  Regex32 := TRegex32.Create(UnicodeStringToUCS4String(WordPattern),
    [roUtf, roUcp]);
  try
    M16 := Regex16.Match(Text16);
    M32 := Regex32.Match(UnicodeStringToUCS4String(Text16));
    for M8 in Regex8.Matches(Text) do
    begin
      Writeln(Format('%5d  %6d  %11d  %s', [M8.StartOffset, M16.StartOffset,
        M32.StartOffset, M8.Value]));
      M16 := Regex16.Match(Text16, M16.EndOffset);
      M32 := Regex32.Match(UnicodeStringToUCS4String(Text16), M32.EndOffset);
    end;

    Writeln;
    Writeln('First word marked: ',
      Regex16.Replace(Text16, '[$0]', []));
  finally
    Regex32.Free;
    Regex16.Free;
    Regex8.Free;
  end;

  Script := TRegex8.Create('\p{Greek}+|\p{Cyrillic}+|\p{Han}+');
  try
    Writeln('Non-Latin words: ');
    for M8 in Script.Matches(Text) do
      Writeln('  ', M8.Value);
  finally
    Script.Free;
  end;

  Script := TRegex8.Create('münchen', [roUtf, roCaseless]);
  try
    Writeln('Caseless UTF-8: ', Script.Match(Text).Value);
  finally
    Script.Free;
  end;
end.
