# libPasPCRE2
libPasPCRE2 is delphi and object pascal bindings for Perl-compatible Regular Expressions library (PCRE2). Library is a set of functions that implement regular expression pattern matching using the same syntax and semantics as Perl 5.



### Table of contents

* [Requirements](#requirements)
* [Installation](#installation)
* [Usage](#usage)
* [Testing](#testing)
* [Benchmarks](#benchmarks)
* [Examples](#examples)
* [Bindings](#bindings)
  * [Usage example](#usage-example)
* [Object wrapper](#object-wrapper)
  * [Usage example](#usage-example-1)
    * [Match and groups](#match-and-groups)
    * [Iterate over all matches](#iterate-over-all-matches)
    * [Replace and split](#replace-and-split)
    * [Handle errors](#handle-errors)
  * [Behavior](#behavior)



### Requirements

* [PCRE2](https://www.pcre.org/) 10.49 shared libraries `libpcre2-8`, `libpcre2-16` and `libpcre2-32` (`pcre2-8.dll`, `pcre2-16.dll`, `pcre2-32.dll` on Windows). The wrapper links all three widths. It does not use functions newer than PCRE2 10.42, the bindings follow the 10.49 headers.
* [Embarcadero (R) Rad Studio](https://www.embarcadero.com)
* [Free Pascal Compiler](http://freepascal.org)
* [Lazarus IDE](http://www.lazarus.freepascal.org/) (optional)



Library is tested for 

- Embarcadero (R) Delphi 10.3 on Windows 7 Service Pack 1 (Version 6.1, Build 7601, 64-bit Edition)
- FreePascal Compiler (3.2.0) and Lazarus IDE (2.0.10) on Ubuntu Linux 5.8.0-33-generic x86_64
- FreePascal Compiler (3.2.2), Lazarus IDE (4.8) and PCRE2 (10.49) on Arch Linux x86_64



### Installation

Get the sources with submodules and add the *source* and *pascalutils/source* directories to the project search path. For FPC add these directories to the *fpc.cfg* file.

```
git clone --recursive https://github.com/isemenkov/libpaspcre2
```



### Usage

Clone the repository `git clone --recursive https://github.com/isemenkov/libpaspcre2`.

Add the unit you want to use to the `uses` clause.



### Testing

The unit tests use the fpcunit console runner (DUnit for the Delphi project) and need the PCRE2 shared libraries installed.

```
git submodule update --init --recursive
unit-tests/run-tests.sh
```

`run-tests.sh` builds with plain `fpc` (no Lazarus needed), runs all tests and reports heaptrc leaks; set `LEAK_CHECK=1` to fail on leaks. `unit-tests/build-examples.sh` checks that the examples compile. Every test case also fails when a single test leaves heap memory allocated. With Lazarus installed, `lazbuild unit-tests/libpaspcre2_testproject.lpi` also works. Pass `FPCFLAGS=-Fl<dir>` when PCRE2 is not installed in a system library directory.

Memory allocated by PCRE2 itself is not seen by heaptrc. Run `FPCFLAGS="-dLSAN -k-llsan" unit-tests/run-tests.sh` to check it with LeakSanitizer, the runner exits with code 1 when it finds a leak.



### Benchmarks

```
benchmarks/run-benchmarks.sh [scale]
```

Builds `benchmarks/libpaspcre2_benchmark.lpr` with `fpc -O3` and prints time, heap allocations per operation and heap bytes left allocated after each benchmark. Allocations count only the Free Pascal heap; memory PCRE2 allocates with `malloc` is not counted.



### Examples

1. [RawBindings](https://github.com/isemenkov/libpaspcre2/tree/master/examples/RawBindings) finds all dates in a text with the C API: `pcre2_compile_8`, a `pcre2_match_8` loop driven by `pcre2_next_match_8` and named groups read from the offset vector.
2. [LogParser](https://github.com/isemenkov/libpaspcre2/tree/master/examples/LogParser) parses log lines with `TRegex8`, named groups and `Matches`, counts messages per level and sums request durations.
3. [Grep](https://github.com/isemenkov/libpaspcre2/tree/master/examples/Grep) is a small grep and sed: `Grep [-i] [-o] [-r REPLACEMENT] PATTERN [FILE...]` prints matching lines, only the matches (`-o`) or every line with the matches replaced (`-r '$2 $1'`).
4. [Unicode](https://github.com/isemenkov/libpaspcre2/tree/master/examples/Unicode) matches the same text with `TRegex8`, `TRegex16` and `TRegex32` and shows the offsets in bytes, UTF-16 code units and code points, Unicode properties (`\p{Greek}`) and caseless UTF-8 matching.

Each example has a Lazarus project (`.lpi`), or build one with `fpc -Fu../../source <Example>.lpr` in its directory.



### Bindings

[libpaspcre2.pas](https://github.com/isemenkov/libpaspcre2/blob/master/source/libpaspcre2.pas) file contains the PCRE2 10.49 translated headers to use this library in pascal programs. You can find C API documentation at [www.pcre.org](https://www.pcre.org/current/doc/html/) website.

`PCRE2_SIZE` is `size_t` (`SizeUInt`), opaque PCRE2 structures are empty records used through their pointer types (`ppcre2_code_8`, `ppcre2_match_data_8`, ...). Callbacks are plain `cdecl` functions.

#### Usage example

```pascal
uses
  libpaspcre2;

var
  re : ppcre2_code_8;
  match_data : ppcre2_match_data_8;
  subject : AnsiString;
  error_buffer : array [0 .. 255] of AnsiChar;
  error_number, rc : Integer;
  error_offset : PCRE2_SIZE;
  ovector : PPCRE2_SIZE;
  substring : AnsiString;
begin
  subject := 'card: 5111 2222 3333 4444.';
  re := pcre2_compile_8(PCRE2_SPTR8(PAnsiChar('(5[1-5]\d{2}(?: ?\d{4}){3})')),
    PCRE2_ZERO_TERMINATED, 0, @error_number, @error_offset, nil);
  if re = nil then
  begin
    pcre2_get_error_message_8(error_number, PPCRE2_UCHAR8(@error_buffer[0]),
      Length(error_buffer));
    raise Exception.CreateFmt('PCRE2 compilation failed at offset %d: %s',
      [error_offset, error_buffer]);
  end;

  match_data := pcre2_match_data_create_from_pattern_8(re, nil);
  rc := pcre2_match_8(re, PCRE2_SPTR8(PAnsiChar(subject)), Length(subject), 0,
    0, match_data, nil);
  if rc > 0 then
  begin
    ovector := pcre2_get_ovector_pointer_8(match_data);
    SetString(substring, PAnsiChar(subject) + ovector[2],
      ovector[3] - ovector[2]);
    Writeln(substring);
  end else if rc <> PCRE2_ERROR_NOMATCH then
    Writeln('Matching error ', rc);

  pcre2_match_data_free_8(match_data);
  pcre2_code_free_8(re);
end;
```



### Object wrapper

[paspcre2.pas](https://github.com/isemenkov/libpaspcre2/blob/master/source/paspcre2.pas) file contains the PCRE2 object wrapper. `TRegex8` works on `UTF8String`, `TRegex16` on `UnicodeString` and `TRegex32` on `UCS4String`, all three have the same methods.

#### Usage example

##### Match and groups

```pascal
uses
  paspcre2;

var
  Regex : TRegex8;
  M : TRegex8.TMatch;
begin
  Regex := TRegex8.Create('(?<user>[\w.]+)@(?<host>[\w.]+)', [roUtf, roCaseless]);
  try
    if Regex.IsMatch('mail: john@example.com') then
    begin
      M := Regex.Match('mail: john@example.com');
      Writeln(M.Value);              { john@example.com }
      Writeln(M[1]);                 { john }
      Writeln(M.Named['host']);      { example.com }
      Writeln(M.StartOffset);        { 6 }
    end;
  finally
    FreeAndNil(Regex);
  end;
end;
```

##### Iterate over all matches

```pascal
for M in Regex.Matches('a@b.c, d@e.f') do
  Writeln(M.Value, ' at ', M.StartOffset);
```

##### Replace and split

```pascal
Writeln(Regex.Replace('john@example.com', '${host}: $1'));
Writeln(Regex.Replace('a@b.c, d@e.f', '<$0>', []));   { only the first match }

Separator := TRegex8.Create('\s*,\s*');
for Part in Separator.Split('a, b ,c') do
  Writeln(Part);
Separator.Free;
```

##### Handle errors

```pascal
try
  TRegex8.Create('a(b').Free;
except
  on E : ERegexCompileError do
    Writeln(E.Message, ' ', E.ErrorCode, ' at ', E.Offset);
end;
```

#### Behavior

* Options: `roCaseless`, `roMultiline`, `roDotAll`, `roExtended`, `roExtendedMore`, `roUngreedy`, `roAnchored`, `roEndAnchored`, `roNoAutoCapture`, `roDupNames`, `roUtf`, `roUcp`, `roLiteral`, `roMatchInvalidUtf`, `roAllowEmptyClass`, `roDollarEndOnly`, `roFirstLine` map to the `PCRE2_*` compile options. `roJit` JIT compiles the pattern, it is ignored when PCRE2 has no JIT support (`JitCompiled` tells). The default is `[roUtf]`.
* Offsets are 0-based and count code units: bytes for `TRegex8`, UTF-16 code units for `TRegex16`, code points for `TRegex32`. `EndOffset` is the offset after the match.
* `TMatch` keeps a reference to the subject, it stays valid after the regex is used again. `Named` needs the regex object alive. A failed match has `Success = False`, `GroupCount = 0` and an empty `Value`.
* An unset group returns an empty string and `PCRE2_UNSET` offsets. A group number out of range or an unknown group name raises `EPcre2Error`. With `roDupNames`, `Named` returns the first set group of that name.
* `Matches` follows Perl global matching: after an empty match the next attempt starts at the same position and must not be empty, then the search moves on by one character (a whole UTF character, and over CR LF when it is a newline). The subject is validated once, not on every match.
* `Replace` uses `pcre2_substitute`: `$1`, `${name}` and `$0` in the replacement. `rpGlobal` (default) replaces all matches, `rpExtended` enables `\U`, `\L` and `${1:+set:unset}`, `rpLiteral` takes the replacement as is, `rpUnsetEmpty` and `rpUnknownUnset` relax group references.
* `Split` returns the text between matches, empty matches are ignored. A subject without matches gives one element.
* Invalid UTF raises `ERegexMatchError` unless `roMatchInvalidUtf` is set or `roUtf` is not set. Compile errors raise `ERegexCompileError` with the pattern offset, match errors such as exceeded `MatchLimit`, `DepthLimit` or `HeapLimit` raise `ERegexMatchError`. `ErrorCode` is the PCRE2 error code.
* `TRegex32` arguments may end with the zero element `UnicodeStringToUCS4String` adds, it is not part of the text; returned strings end with it.
* A regex object owns its match data, do not use one object from several threads at the same time.
* On Unix FPC programs need the `cwstring` unit for correct conversions between `UTF8String`, `String` and `UnicodeString`.
