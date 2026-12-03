FUNCTION_BLOCK PackingLane
VAR_INPUT
  Run, Selected, AtStop, Present, BladeUp, BladeDown, AccessClear : BOOL;
  Contents, Capacity : DINT;
  HoldTime, ClearLimit : TIME;
END_VAR
VAR_OUTPUT
  RaiseBlade : BOOL := TRUE;
  Releasing, Cleared, Full : BOOL;
  ErrorCode : INT;
  Total : DINT;
END_VAR
VAR
  HoldTimer, BladeTimer, ClearTimer, AtStopTimer : TON;
  StartCount : DINT;
END_VAR

Cleared := FALSE;
ErrorCode := 0;
IF NOT Selected THEN Releasing := FALSE; END_IF;
Full := Contents >= Capacity;
RaiseBlade := NOT Releasing;

HoldTimer(IN := Run AND Selected AND NOT Releasing AND AtStop AND BladeUp, PT := HoldTime);
BladeTimer(IN := Run AND Selected AND ((RaiseBlade AND NOT BladeUp)
            OR (Releasing AND NOT BladeDown)), PT := T#1250ms);
AtStopTimer(IN := Run AND Selected AND NOT Releasing AND NOT AtStop, PT := T#4s);
ClearTimer(IN := Run AND Selected AND Releasing, PT := ClearLimit);

IF Run AND Selected THEN
  IF NOT Present THEN
    ErrorCode := 2;
  ELSIF BladeTimer.Q THEN
    ErrorCode := 3;
  ELSIF ClearTimer.Q OR AtStopTimer.Q THEN
    ErrorCode := 4;
  ELSIF Releasing THEN
    IF Contents > StartCount AND NOT AtStop THEN
      Total := Total + 1;
      Cleared := TRUE;
      Releasing := FALSE;
    END_IF;
  ELSIF HoldTimer.Q AND NOT Full AND AccessClear THEN
    StartCount := Contents;
    Releasing := TRUE;
  END_IF;
END_IF;
END_FUNCTION_BLOCK
