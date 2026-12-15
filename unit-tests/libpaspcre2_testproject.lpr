program libpaspcre2_testproject;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cwstring,{$ENDIF} Classes, consoletestrunner, paspcre2testcase, testcase_bindings,
  testcase_wrapper;

{$IFDEF LSAN}
{ FPC programs exit without running libc atexit handlers, so LeakSanitizer
  has to be asked for the PCRE2 leak report explicitly. }
function LsanLeakCheck : Integer; cdecl;
  external name '__lsan_do_recoverable_leak_check';
{$ENDIF}

var
  App : TTestRunner;

begin
  DefaultFormat := fPlain;
  DefaultRunAllTests := True;
  App := TTestRunner.Create(nil);
  App.Initialize;
  App.Title := 'libPasPCRE2 unit tests';
  App.Run;
  App.Free;
  {$IFDEF LSAN}
  if LsanLeakCheck <> 0 then
    ExitCode := 1;
  {$ENDIF}
end.
