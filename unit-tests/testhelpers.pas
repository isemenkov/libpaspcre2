unit testhelpers;

{$IFDEF FPC}
  {$mode objfpc}{$H+}
{$ENDIF}

interface

uses
  SysUtils{$IFDEF FPC}, fpcunit{$ELSE}, TestFramework{$ENDIF};

type
  { Fails a test which leaves heap memory allocated after its TearDown. }
  TLeakCheckTestCase = class(TTestCase)
  {$IFDEF FPC}
  protected
    procedure RunBare; override;
  public
    class procedure AssertEquals (AExpected : Int64; AActual : QWord);
      overload;
  {$ELSE}
  public
    procedure AssertTrue (const AMessage : String; ACondition : Boolean);
      overload;
    procedure AssertTrue (ACondition : Boolean); overload;
    procedure AssertFalse (ACondition : Boolean);
    procedure AssertEquals (AExpected, AActual : Int64); overload;
    procedure AssertEquals (const AExpected, AActual : String); overload;
  {$ENDIF}
  end;

implementation

{$IFDEF FPC}
procedure TLeakCheckTestCase.RunBare;
var
  HeapUsed : PtrUInt;
begin
  HeapUsed := GetFPCHeapStatus.CurrHeapUsed;
  inherited RunBare;
  if GetFPCHeapStatus.CurrHeapUsed <> HeapUsed then
    Fail(Format('Heap leak: %d bytes',
      [PtrInt(GetFPCHeapStatus.CurrHeapUsed) - PtrInt(HeapUsed)]));
end;

class procedure TLeakCheckTestCase.AssertEquals (AExpected : Int64;
  AActual : QWord);
begin
  AssertTrue(Format('Expected <%d> but was <%u>', [AExpected, AActual]),
    (AExpected >= 0) and (QWord(AExpected) = AActual));
end;
{$ELSE}
procedure TLeakCheckTestCase.AssertTrue (const AMessage : String;
  ACondition : Boolean);
begin
  CheckTrue(ACondition, AMessage);
end;

procedure TLeakCheckTestCase.AssertTrue (ACondition : Boolean);
begin
  CheckTrue(ACondition);
end;

procedure TLeakCheckTestCase.AssertFalse (ACondition : Boolean);
begin
  CheckFalse(ACondition);
end;

procedure TLeakCheckTestCase.AssertEquals (AExpected, AActual : Int64);
begin
  CheckEquals(AExpected, AActual);
end;

procedure TLeakCheckTestCase.AssertEquals (const AExpected, AActual : String);
begin
  CheckEquals(AExpected, AActual);
end;
{$ENDIF}

end.
