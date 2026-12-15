program libpaspcre2_testproject;
{

  Delphi DUnit Test Project
  -------------------------
  This project contains the DUnit test framework and the GUI/Console test runners.
  Add "CONSOLE_TESTRUNNER" to the conditional defines entry in the project options
  to use the console test runner.  Otherwise the GUI test runner will be used by
  default.

}

{$IFDEF CONSOLE_TESTRUNNER}
{$APPTYPE CONSOLE}
{$ENDIF}

uses
  DUnitTestRunner,

  testhelpers in '../unit-tests/testhelpers.pas',
  paspcre2testcase in '../unit-tests/paspcre2testcase.pas';

{$R *.RES}

begin
  DUnitTestRunner.RunRegisteredTests;
end.

