(* Modified HyTek Main Sortation. One tracked product on the line, plus independently
   buffered collection containers, an XYZ transfer gantry, and a tote stacker. *)
VAR_INPUT
  ResetButton, ScanEye, Position1, Position2, PackEye1, PackEye2, PackEye3 : BOOL;
  MainRunning, Diverter1Extended, Diverter2Extended : BOOL;
  Blade1Up, Blade2Up, Blade3Up, Blade1Down, Blade2Down, Blade3Down : BOOL;
  Bin1Present, Bin2Present, Bin3Present, Bin1Pick, Bin2Pick, Bin3Pick : BOOL;
  Bin1Count, Bin2Count, Bin3Count, TruckRemaining, ConveyorProducts : DINT;
  DockArrived, DockHeld, DockFault, StoreArrived, StoreHeld, StoreFault : BOOL;
  DockRange, GantryRange, MainVelocityRaw : REAL;
  UnloadReady, UnloadLoaded, UnloadFault, TrailerReady : BOOL;
  GantryArrived, GantryHeld, GantryFault, ToteLoaded : BOOL;
  GantryActualX, GantryActualY, GantryActualZ, UnloadActual : REAL;
  StoreActualX, StoreActualY, StoreActualZ, StoreActualReach : REAL;
  Aisle1Level1, Aisle1Level2, Aisle1Level3 : DINT;
  Aisle2Level1, Aisle2Level2, Aisle2Level3 : DINT;
  Aisle3Level1, Aisle3Level2, Aisle3Level3 : DINT;
  Aisle4Level1, Aisle4Level2, Aisle4Level3 : DINT;
  ConveyorAvailable : BOOL := TRUE;
  StoragePermit : BOOL := TRUE;
  SpeedSetting : REAL := 1.25;
  SmallHeight : REAL := 0.315;
  MediumHeight : REAL := 0.465;
  SmallHold : TIME := T#3s;
  MediumHold : TIME := T#5s;
  LargeHold : TIME := T#5s;
  Capacity1, Capacity2, Capacity3 : DINT := 2;
END_VAR
VAR_OUTPUT
  StatusLight, OperatorState, FaultCode, DockStage, StorageStage, RobotProducts : INT;
  InductedProduct, PickedProduct, LastStoredProduct, LastStoredSlot : INT;
  InductionRun, MainRun, LaneRun, ContainerRun : BOOL;
  Bin1Full, Bin2Full, Bin3Full, RackFull, TruckEmpty, RunComplete : BOOL;
  DockEnable, StoreEnable, DockGrip, StoreGrip, DockBusy, StoreBusy, DockReady, StoreReady : BOOL;
  DockX, DockTravel, DockHeight, DockReach : REAL;
  UnloadEnable, UnloadRun, GantryEnable, GantryGrip, SecureTote, TrailerDoorOpen : BOOL;
  UnloadDemand, GantryX, GantryTravel, GantryHeight : REAL;
  NestIndex : INT;
  TotesTransferred : DINT;
  StoreX, StoreTravel, StoreHeight, StoreReach : REAL;
  HmiScanEye : BOOL;
  HmiScanRange, HmiActualSpeed : REAL;
  ConveyorRate, StorageUtilization, Throughput, LastRobotSeconds, AverageRobotSeconds : REAL;
  InitialLoaded, HmiTruck, HmiConveyor, HmiBin1, HmiBin2, HmiBin3 : DINT;
  SmallSorted, MediumSorted, LargeSorted, StoredProducts, OccupiedLocations, Exceptions : DINT;
END_VAR
VAR
  StartButton AT %IX0.0 : BOOL;
  StopButton AT %IX0.1 : BOOL;
  EStopButton AT %IX0.2 : BOOL; (* normally closed *)
  InductionEye AT %IX1.0 : BOOL;
  ScanRange AT %ID20 : REAL;
  GreenLight AT %QX0.0 : BOOL;
  RedLight AT %QX0.2 : BOOL;
  Diverter1 AT %QX3.0 : BOOL;
  Diverter2 AT %QX3.1 : BOOL;
  L1_BladeCmd AT %QX4.0 : BOOL;
  L2_BladeCmd AT %QX5.0 : BOOL;
  L3_BladeCmd AT %QX6.0 : BOOL;
  StartEvent, ResetEvent : R_TRIG;
  Startup, Shutdown : TON;
  DockAge, StoreAge, DockWatch, StoreWatch, LineWatch, ScanDelay : TON;
  DockGripTimer, StoreGripTimer, DivertWatch, JamEye, PusherSettle, InductionTransit : TON;
  Pack1, Pack2, Pack3 : PackingLane;
  Run, Transport, RackAccessible : BOOL;
  LineStage, LastLine, CartonLane, DockSlot, DockRetry, LastDock : INT;
  StoreLane, StoreCandidate, StoreRetry, LastStore, PreviousFault : INT;
  ReservedSlot : INT := -1;
  SlotProduct : ARRAY[0..119] OF INT;
  SlotStates : ARRAY[0..119] OF INT; (* 0 empty, 1 reserved, 2 occupied *)
  ShelfBitmap, PreviousBitmap : ARRAY[0..11] OF DINT;
  RefreshInventory : BOOL := TRUE;
  Powers : ARRAY[0..9] OF DINT := [1,2,4,8,16,32,64,128,256,512];
  ToteQueue : ARRAY[0..5] OF INT;
  QueueHead, QueueSize : ARRAY[1..3] OF INT;
  QueueIndex : INT;
  ToteCount : ARRAY[1..3] OF DINT;
  ToteZ : ARRAY[1..3] OF REAL := [2.50,6.25,11.54];
  TotePick : ARRAY[1..3] OF BOOL;
  LaneReleased : ARRAY[1..3] OF BOOL;
  DockPickX, DockPickReach, DockPickHeight, DockProductHeight : REAL;
  StorePickHeight, StoreProductHeight, StorePickZ : REAL;
  NestX, NestZ : REAL;
  GantryAge, GantryGripTimer, UnloadWatch : TON;
  GantryAtTarget : BOOL;
  PutX, PutZ, PutShelfHeight : REAL;
  BestScore, Score, CandidateX, CandidateZ, CandidateBase, Height : REAL;
  PickWord, PickBay, PickAisle, PickLevel, ii, kk, SelectedWord, SelectedBay : INT;
  Occupied, CandidateFound, SlotBlocked : BOOL;
  CycleTicks, TotalRobotTicks, RobotCycles : DINT;
  SecondTicks, RateIndex : INT;
  RateWindow : ARRAY[0..59] OF DINT;
  WindowTotal : DINT;
  TravelLimit, ReleaseLimit : TIME;
  DockAtTarget, StoreAtTarget : BOOL;
END_VAR

(* The simulated emergency stop is a normally closed input and requires reset and Start. *)
StartEvent(CLK := StartButton);
ResetEvent(CLK := ResetButton);
Startup(IN := OperatorState = 1, PT := T#2s);
Shutdown(IN := OperatorState = 3, PT := T#300ms);

IF NOT EStopButton THEN
  OperatorState := 5;
ELSIF OperatorState = 5 THEN
  IF ResetEvent.Q THEN
    FaultCode := 0;
    OperatorState := 0;
  END_IF;
ELSIF FaultCode <> 0 THEN
  OperatorState := 4;
  IF ResetEvent.Q THEN
    FaultCode := 0;
    OperatorState := 0;
  END_IF;
ELSE
  CASE OperatorState OF
    0: IF StartEvent.Q THEN OperatorState := 1; END_IF;
    1:
      IF StopButton THEN OperatorState := 3;
      ELSIF Startup.Q THEN OperatorState := 2;
      END_IF;
    2: IF StopButton THEN OperatorState := 3; END_IF;
    3: IF Shutdown.Q THEN OperatorState := 0; END_IF;
  END_CASE;
END_IF;

Run := OperatorState = 2;
Transport := Run AND ConveyorAvailable;
GreenLight := Run;
RedLight := OperatorState >= 4;
StatusLight := 2;
IF GreenLight THEN StatusLight := 4;
ELSIF OperatorState = 4 THEN StatusLight := 3;
ELSIF RedLight THEN StatusLight := 1;
END_IF;
ConveyorRate := LIMIT(0.35, SpeedSetting, 1.5);
TravelLimit := T#22s;
ReleaseLimit := T#6s;
IF ConveyorRate < 0.75 THEN
  TravelLimit := T#45s;
  ReleaseLimit := T#12s;
END_IF;
ContainerRun := Run;
InitialLoaded := INT_TO_DINT(TruckSlots);
HmiTruck := TruckRemaining;
HmiConveyor := ConveyorProducts;
HmiScanEye := ScanEye;
HmiScanRange := ScanRange;
HmiActualSpeed := MainVelocityRaw / 30.0;
HmiBin1 := Bin1Count;
HmiBin2 := Bin2Count;
HmiBin3 := Bin3Count;
TruckEmpty := TruckRemaining = 0;
DockBusy := DockStage <> 0;
StoreBusy := StorageStage <> 0;
DockReady := Transport AND NOT DockBusy;
StoreReady := Run AND NOT StoreBusy AND StoragePermit;
RobotProducts := 0;
IF DockHeld THEN RobotProducts := RobotProducts + 1; END_IF;
IF StoreHeld OR GantryHeld THEN RobotProducts := RobotProducts + 1; END_IF;

(* Arm commands are decoded from the current sequence step. Asynchronous
   feedback has one 40 ms settling window after every command change. *)
TrailerDoorOpen := TRUE;
UnloadEnable := Transport;
UnloadDemand := -0.45;
UnloadWatch(IN := Transport AND NOT UnloadReady, PT := T#4s);
DockEnable := Transport;
DockTravel := 0.0;
DockX := DockPickX;
DockReach := 0.0;
DockHeight := 1.78;
CASE DockStage OF
  10:
    DockHeight := 1.27;
  20, 25:
    DockHeight := 1.27;
    DockReach := DockPickReach;
  30, 40, 41:
    DockHeight := DockPickHeight;
    DockReach := DockPickReach;
  50:
    DockHeight := 1.78;
    DockReach := DockPickReach;
  70, 80, 90, 100:
    DockX := 0.0;
    DockReach := -0.18;
    IF DockStage = 80 OR DockStage = 90 THEN
      DockHeight := 1.0 + DockProductHeight + 0.025;
    END_IF;
  0, 110:
    DockX := 0.0;
END_CASE;
DockGrip := DockStage = 40 OR (DockStage >= 50 AND DockStage <= 80);
DockAge(IN := Transport AND DockStage = LastDock, PT := T#40ms);
DockAtTarget := DockArrived AND DockAge.Q;
DockGripTimer(IN := Transport AND (DockStage = LastDock AND (DockStage = 40 OR DockStage = 90)), PT := T#320ms);
DockWatch(IN := Transport AND DockStage <> 0 AND DockStage <> 70 AND DockStage = LastDock, PT := T#9s);

ToteCount[1] := Bin1Count; ToteCount[2] := Bin2Count; ToteCount[3] := Bin3Count;
TotePick[1] := Bin1Pick; TotePick[2] := Bin2Pick; TotePick[3] := Bin3Pick;
InductionRun := Transport AND (LineStage <= 10) AND DockStage <> 80 AND DockStage <> 90;
UnloadRun := InductionRun AND UnloadReady;
MainRun := Transport AND (LineStage <= 10 OR LineStage = 70
                           OR (CartonLane = 3 AND LineStage = 95));
LaneRun := Transport AND LineStage >= 70;
Diverter1 := Transport AND LineStage = 90 AND CartonLane = 1;
Diverter2 := Transport AND LineStage = 90 AND CartonLane = 2;
ScanDelay(IN := Transport AND LineStage = 10, PT := T#350ms);
LineWatch(IN := Transport AND (LineStage = 10 OR LineStage = 70 OR LineStage = 80 OR LineStage = 90)
          AND LineStage = LastLine, PT := TravelLimit);
PusherSettle(IN := Transport AND LineStage = 80, PT := T#190ms);
DivertWatch(IN := (Diverter1 AND NOT Diverter1Extended) OR (Diverter2 AND NOT Diverter2Extended), PT := T#1250ms);
JamEye(IN := Transport AND MainRun AND ConveyorProducts > 0 AND (ScanEye OR NOT MainRunning), PT := T#4s);

InductionTransit(IN := Transport AND InductionRun AND ConveyorProducts > 0 AND LineStage = 0
                 AND NOT DockHeld, PT := TravelLimit);

(* A crane can leave the container after lift. Until then the packing stop
   holds release into that container so the two operations cannot interfere. *)
RackAccessible := StorageStage = 0 OR StorageStage >= 235;
Pack1(Run := Transport, Selected := CartonLane = 1 AND LineStage = 95, AtStop := PackEye1,
      Present := Bin1Present, BladeUp := Blade1Up, BladeDown := Blade1Down,
      Contents := Bin1Count, Capacity := LIMIT(1,Capacity1,2), HoldTime := SmallHold, ClearLimit := ReleaseLimit,
      AccessClear := RackAccessible OR StoreLane <> 1);
Pack2(Run := Transport, Selected := CartonLane = 2 AND LineStage = 95, AtStop := PackEye2,
      Present := Bin2Present, BladeUp := Blade2Up, BladeDown := Blade2Down,
      Contents := Bin2Count, Capacity := LIMIT(1,Capacity2,2), HoldTime := MediumHold, ClearLimit := ReleaseLimit,
      AccessClear := RackAccessible OR StoreLane <> 2);
Pack3(Run := Transport, Selected := CartonLane = 3 AND LineStage = 95, AtStop := PackEye3,
      Present := Bin3Present, BladeUp := Blade3Up, BladeDown := Blade3Down,
      Contents := Bin3Count, Capacity := LIMIT(1,Capacity3,2), HoldTime := LargeHold, ClearLimit := ReleaseLimit,
      AccessClear := RackAccessible OR StoreLane <> 3);
L1_BladeCmd := Pack1.RaiseBlade;
L2_BladeCmd := Pack2.RaiseBlade;
L3_BladeCmd := Pack3.RaiseBlade;
Bin1Full := Pack1.Full; Bin2Full := Pack2.Full; Bin3Full := Pack3.Full;
SmallSorted := Pack1.Total; MediumSorted := Pack2.Total; LargeSorted := Pack3.Total;
LaneReleased[1] := Pack1.Releasing;
LaneReleased[2] := Pack2.Releasing;
LaneReleased[3] := Pack3.Releasing;

IF FaultCode = 0 AND Run THEN
  IF NOT (Bin1Present AND Bin2Present AND Bin3Present) THEN FaultCode := 7;
  ELSIF ConveyorProducts > 1 AND NOT (DockHeld AND DockStage >= 70 AND DockStage <= 80) THEN FaultCode := 2;
  ELSIF JamEye.Q THEN FaultCode := 4;
  ELSIF DivertWatch.Q THEN FaultCode := 5;
  ELSIF Pack1.ErrorCode <> 0 OR Pack2.ErrorCode <> 0 OR Pack3.ErrorCode <> 0 THEN FaultCode := 6;
  ELSIF DockWatch.Q OR StoreWatch.Q OR UnloadWatch.Q OR DockFault OR StoreFault
         OR UnloadFault OR GantryFault THEN FaultCode := 9;
  ELSIF StorageStage > 340 AND StorageStage <= 395 AND NOT StoreHeld THEN FaultCode := 8;
  ELSIF LineWatch.Q OR InductionTransit.Q THEN FaultCode := 4;
  END_IF;
END_IF;

(* Keep the source carrier correctly positioned and wait for an empty induction.
   Package masses are authored with the actual bodies, and height is measured. *)
LastDock := DockStage;
IF Transport AND FaultCode = 0 THEN
  CASE DockStage OF
    0:
      IF NOT TruckEmpty AND DockSlot >= TruckSlots THEN
        FaultCode := 11;
      ELSIF TrailerReady AND UnloadReady AND NOT UnloadLoaded AND NOT InductionEye AND InductedProduct = 0
          AND ConveyorProducts = 0 AND LineStage = 0
          AND NOT TruckEmpty AND DockSlot < TruckSlots THEN
        IF SlotMass[DockSlot] > 12.0 THEN FaultCode := 11;
        ELSE
          InductedProduct := DockSlot + 1;
          DockPickX := INT_TO_REAL((DockSlot MOD 5) - 2) * 0.44;
          DockPickReach := -1.28 - INT_TO_REAL(DockSlot / 5) * 0.48;
          DockRetry := 0;
          DockStage := 10;
        END_IF;
      END_IF;
    10: IF DockAtTarget THEN DockStage := 20; END_IF;
    20: IF DockAtTarget THEN DockStage := 25; END_IF;
    25:
      IF DockAge.Q THEN
        IF DockRange >= 1.43 THEN
          DockSlot := DockSlot + 1;
          InductedProduct := 0;
          DockStage := 0;
        ELSIF DockRange < 0.65 OR DockRange > 1.16 THEN FaultCode := 11;
        ELSE
          DockProductHeight := 1.286 - DockRange - 0.007;
          DockPickHeight := 1.293 - DockRange;
          DockStage := 30;
        END_IF;
      END_IF;
    30: IF DockAtTarget THEN DockStage := 40; END_IF;
    40:
      IF DockGripTimer.Q THEN
        IF DockHeld THEN DockStage := 50;
        ELSIF DockRetry < 3 THEN DockRetry := DockRetry + 1; DockStage := 41;
        ELSE FaultCode := 8;
        END_IF;
      END_IF;
    41: IF DockAge.Q THEN DockStage := 40; END_IF;
    50:
      IF NOT DockHeld THEN FaultCode := 8;
      ELSIF DockAtTarget THEN DockStage := 60;
      END_IF;
    60: IF DockAtTarget THEN DockStage := 70; END_IF;
    70:
      IF DockAtTarget AND NOT UnloadLoaded AND NOT InductionEye THEN DockStage := 80; END_IF;
    80: IF DockAtTarget THEN DockStage := 90; END_IF;
    90:
      IF DockGripTimer.Q THEN
        IF NOT DockHeld AND UnloadLoaded THEN DockStage := 100;
        ELSE FaultCode := 8;
        END_IF;
      END_IF;
    100: IF DockAtTarget THEN DockStage := 110; END_IF;
    110:
      IF DockAtTarget THEN
        DockSlot := DockSlot + 1;
        DockStage := 0;
      END_IF;
  END_CASE;
END_IF;

(* A physical eye opens a tracking record. The range device measures height
   only, and a bad sample stops the carrier before it reaches either branch. *)
LastLine := LineStage;
IF Transport AND FaultCode = 0 THEN
  CASE LineStage OF
    0: IF ScanEye THEN LineStage := 10; END_IF;
    10:
      Height := 0.75 - ScanRange;
      IF ScanEye AND Height >= 0.12 AND Height <= 0.61 AND SmallHeight < MediumHeight THEN
        IF Height < SmallHeight THEN CartonLane := 1;
        ELSIF Height < MediumHeight THEN CartonLane := 2;
        ELSE CartonLane := 3;
        END_IF;
        LineStage := 70;
      ELSIF ScanDelay.Q THEN
        FaultCode := 3;
      END_IF;
    70:
      IF (CartonLane = 1 AND Position1) OR (CartonLane = 2 AND Position2) THEN
        LineStage := 80;
      ELSIF CartonLane = 3 AND PackEye3 THEN
        LineStage := 95;
      END_IF;
    80: IF PusherSettle.Q AND NOT MainRunning THEN LineStage := 90; END_IF;
    90:
      IF (CartonLane = 1 AND PackEye1 AND Diverter1Extended)
          OR (CartonLane = 2 AND PackEye2 AND Diverter2Extended) THEN LineStage := 95;
      END_IF;
    95:
      IF Pack1.Cleared OR Pack2.Cleared OR Pack3.Cleared THEN
        IF InductedProduct <= 0 OR QueueSize[CartonLane] >= 2 THEN
          FaultCode := 13;
        ELSE
          QueueIndex := (CartonLane - 1) * 2 + (QueueHead[CartonLane] + QueueSize[CartonLane]) MOD 2;
          ToteQueue[QueueIndex] := InductedProduct;
          QueueSize[CartonLane] := QueueSize[CartonLane] + 1;
          InductedProduct := 0;
          LineStage := 0;
        END_IF;
      END_IF;
  END_CASE;
END_IF;

ShelfBitmap[0] := Aisle1Level1; ShelfBitmap[1] := Aisle1Level2; ShelfBitmap[2] := Aisle1Level3;
ShelfBitmap[3] := Aisle2Level1; ShelfBitmap[4] := Aisle2Level2; ShelfBitmap[5] := Aisle2Level3;
ShelfBitmap[6] := Aisle3Level1; ShelfBitmap[7] := Aisle3Level2; ShelfBitmap[8] := Aisle3Level3;
ShelfBitmap[9] := Aisle4Level1; ShelfBitmap[10] := Aisle4Level2; ShelfBitmap[11] := Aisle4Level3;
FOR ii := 0 TO 11 DO
  IF ShelfBitmap[ii] <> PreviousBitmap[ii] THEN
    PreviousBitmap[ii] := ShelfBitmap[ii];
    RefreshInventory := TRUE;
  END_IF;
END_FOR;
IF RefreshInventory THEN
  RefreshInventory := FALSE;
  OccupiedLocations := 0;
  FOR ii := 0 TO 119 DO
    PickWord := ii / 10;
    PickBay := ii MOD 10;
    Occupied := SlotOccupied(Bitmap := ShelfBitmap[PickWord], BitWeight := Powers[PickBay]);
    IF ii <> ReservedSlot THEN
      IF Occupied THEN SlotStates[ii] := 2;
      ELSE SlotStates[ii] := 0; SlotProduct[ii] := 0;
      END_IF;
    END_IF;
    IF SlotStates[ii] = 2 THEN OccupiedLocations := OccupiedLocations + 1; END_IF;
  END_FOR;
END_IF;
RackFull := OccupiedLocations >= 120;
StorageUtilization := DINT_TO_REAL(OccupiedLocations) * 100.0 / 120.0;

(* Pick from a confirmed bulk-bin position. Raise before any horizontal
   transfer, lower over the selected empty tote, and confirm its load. *)
GantryEnable := Run;
GantryX := 2.44;
GantryTravel := 2.50;
GantryHeight := 3.75;
IF StorageStage >= 200 AND StorageStage < 235 THEN
  GantryTravel := StorePickZ;
  CASE StorageStage OF
    205, 210: GantryHeight := 1.69;
    215, 220, 221: GantryHeight := StorePickHeight;
  END_CASE;
ELSIF StorageStage >= 235 AND StorageStage <= 247 THEN
  GantryX := NestX;
  GantryTravel := NestZ;
  IF StorageStage = 240 OR StorageStage = 245 THEN
    GantryHeight := 0.922 + StoreProductHeight + 0.023;
  END_IF;
END_IF;
GantryGrip := StorageStage = 220 OR (StorageStage >= 230 AND StorageStage <= 240);
GantryAge(IN := Run AND StorageStage = LastStore, PT := T#40ms);
GantryAtTarget := GantryArrived AND GantryAge.Q;
GantryGripTimer(IN := Run AND (StorageStage = 220 OR StorageStage = 245), PT := T#400ms);
SecureTote := StorageStage = 248;

(* Fork geometry uses a fixed 1.05 m insertion. X/Z changes occur with
   retracted forks, and low moves occur at a known tote or rack address. *)
StoreEnable := Run;
StoreX := 8.0;
StoreTravel := 2.50;
StoreHeight := 3.75;
StoreReach := 0.0;
IF StorageStage >= 310 AND StorageStage <= 360 THEN
  StoreX := NestX;
  StoreTravel := NestZ - 1.05;
  CASE StorageStage OF
    320, 330, 340: StoreHeight := 0.839;
    350, 360: StoreHeight := 0.946;
  END_CASE;
  IF StorageStage >= 330 AND StorageStage <= 350 THEN StoreReach := 1.05; END_IF;
ELSIF StorageStage >= 365 AND StorageStage <= 450 THEN
  StoreX := NestX;
  StoreTravel := NestZ - 1.05;
  IF StorageStage >= 370 THEN
    StoreX := PutX;
    StoreTravel := PutZ;
  END_IF;
  CASE StorageStage OF
    380, 390: StoreHeight := PutShelfHeight + 0.105;
    395, 400, 410: StoreHeight := PutShelfHeight + 0.022;
  END_CASE;
  IF StorageStage >= 390 AND StorageStage <= 400 THEN StoreReach := 1.05; END_IF;
END_IF;
StoreGrip := StorageStage >= 340 AND StorageStage <= 395;
StoreAge(IN := Run AND StorageStage = LastStore, PT := T#40ms);
StoreAtTarget := StoreArrived AND StoreAge.Q;
StoreGripTimer(IN := Run AND (StorageStage = 340 OR StorageStage = 400 OR StorageStage = 248), PT := T#400ms);
StoreWatch(IN := Run AND StorageStage <> 0 AND StorageStage = LastStore, PT := T#12s);
SlotBlocked := FALSE;
IF ReservedSlot >= 0 THEN
  SlotBlocked := SlotOccupied(Bitmap := ShelfBitmap[SelectedWord], BitWeight := Powers[SelectedBay]);
END_IF;

(* Pick an accessible parcel, reserve the nearest compatible shelf, then
   keep the mast in the aisle while extending the load horizontally. *)
LastStore := StorageStage;
IF Run AND FaultCode = 0 THEN
  CASE StorageStage OF
    0:
      IF StoragePermit AND NOT RackFull AND TotesTransferred < 30 THEN
        StoreCandidate := 0;
        FOR kk := 1 TO 3 DO
          IF TotePick[kk] AND ToteCount[kk] > 0 AND QueueSize[kk] > 0 AND NOT LaneReleased[kk] THEN
            IF StoreCandidate = 0 THEN StoreCandidate := kk; END_IF;
          END_IF;
        END_FOR;
        IF StoreCandidate > 0 THEN
          CandidateFound := FALSE;
          BestScore := 999.0;
          FOR ii := 0 TO 119 DO
            IF SlotStates[ii] = 0 THEN
              PickBay := ii MOD 10;
              PickAisle := ii / 30;
              PickLevel := (ii / 10) MOD 3;
              CandidateX := 13.40 + (INT_TO_REAL(PickBay) - 4.5) * 0.88;
              CandidateZ := 1.80 + INT_TO_REAL(PickAisle) * 2.80;
              CandidateBase := INT_TO_REAL(PickLevel + 1) * 0.78 + 0.020;
              Score := ABS(CandidateX - 2.44) + ABS(CandidateZ - ToteZ[StoreCandidate]) + CandidateBase;
              IF PickAisle <> StoreCandidate - 1 THEN Score := Score + 18.0; END_IF;
              IF Score < BestScore THEN
                BestScore := Score;
                CandidateFound := TRUE;
                ReservedSlot := ii;
                PutX := CandidateX;
                PutZ := CandidateZ;
                PutShelfHeight := CandidateBase;
              END_IF;
            END_IF;
          END_FOR;
          IF CandidateFound THEN
            SlotStates[ReservedSlot] := 1;
            SelectedWord := ReservedSlot / 10;
            SelectedBay := ReservedSlot MOD 10;
            StoreLane := StoreCandidate;
            StorePickZ := ToteZ[StoreLane];
            NestIndex := DINT_TO_INT(TotesTransferred);
            NestX := 3.56 + INT_TO_REAL(NestIndex MOD 5) * 0.78;
            NestZ := 2.30 + INT_TO_REAL(NestIndex / 5) * 1.75;
            QueueIndex := (StoreLane - 1) * 2 + QueueHead[StoreLane];
            PickedProduct := ToteQueue[QueueIndex];
            StoreRetry := 0;
            CycleTicks := 0;
            StorageStage := 200;
          END_IF;
        END_IF;
      END_IF;
    200: IF GantryAtTarget THEN StorageStage := 205; END_IF;
    205: IF GantryAtTarget THEN StorageStage := 210; END_IF;
    210:
      IF GantryAge.Q THEN
        IF GantryRange < 0.14 OR GantryRange > 0.72 THEN FaultCode := 8;
        ELSE
          StoreProductHeight := 1.706 - GantryRange - 0.935;
          StorePickHeight := 1.713 - GantryRange;
          StorageStage := 215;
        END_IF;
      END_IF;
    215: IF GantryAtTarget THEN StorageStage := 220; END_IF;
    220:
      IF GantryGripTimer.Q THEN
        IF GantryHeld THEN StorageStage := 230;
        ELSIF StoreRetry < 3 THEN StoreRetry := StoreRetry + 1; StorageStage := 221;
        ELSE FaultCode := 8;
        END_IF;
      END_IF;
    221: IF GantryAge.Q THEN StorageStage := 220; END_IF;
    230:
      IF NOT GantryHeld THEN FaultCode := 8;
      ELSIF GantryAtTarget THEN
        QueueHead[StoreLane] := (QueueHead[StoreLane] + 1) MOD 2;
        QueueSize[StoreLane] := QueueSize[StoreLane] - 1;
        StorageStage := 235;
      END_IF;
    235:
      IF NOT GantryHeld THEN FaultCode := 8;
      ELSIF GantryAtTarget AND NOT ToteLoaded THEN StorageStage := 240;
      END_IF;
    240:
      IF NOT GantryHeld THEN FaultCode := 8;
      ELSIF GantryAtTarget THEN StorageStage := 245;
      END_IF;
    245:
      IF GantryGripTimer.Q THEN
        IF NOT GantryHeld AND ToteLoaded THEN StorageStage := 247;
        ELSE FaultCode := 8;
        END_IF;
      END_IF;
    247: IF GantryAtTarget THEN StorageStage := 248; END_IF;
    248:
      IF StoreGripTimer.Q THEN
        IF ToteLoaded THEN StorageStage := 249;
        ELSE FaultCode := 8;
        END_IF;
      END_IF;
    249: IF GantryAtTarget THEN StorageStage := 310; END_IF;
    310: IF StoreAtTarget THEN StorageStage := 320; END_IF;
    320: IF StoreAtTarget THEN StorageStage := 330; END_IF;
    330: IF StoreAtTarget AND ToteLoaded THEN StorageStage := 340; END_IF;
    340:
      IF StoreAtTarget AND StoreHeld THEN StorageStage := 350;
      ELSIF StoreGripTimer.Q THEN
        IF StoreRetry < 3 THEN StoreRetry := StoreRetry + 1; StorageStage := 330;
        ELSE FaultCode := 8;
        END_IF;
      END_IF;
    350: IF StoreAtTarget AND StoreHeld THEN StorageStage := 360; END_IF;
    360: IF StoreAtTarget AND StoreHeld THEN StorageStage := 365; END_IF;
    365:
      IF StoreAtTarget AND StoreHeld THEN
        IF ToteLoaded THEN FaultCode := 8;
        ELSE
          TotesTransferred := TotesTransferred + 1;
          StorageStage := 370;
        END_IF;
      END_IF;
    370: IF StoreAtTarget AND StoreHeld THEN StorageStage := 380; END_IF;
    380:
      IF StoreAtTarget AND StoreHeld THEN
        IF SlotBlocked THEN FaultCode := 10;
        ELSE StorageStage := 390;
        END_IF;
      END_IF;
    390: IF StoreAtTarget AND StoreHeld THEN StorageStage := 395; END_IF;
    395: IF StoreAtTarget AND StoreHeld THEN StorageStage := 400; END_IF;
    400: IF StoreGripTimer.Q AND NOT StoreHeld THEN StorageStage := 410; END_IF;
    410: IF StoreAtTarget THEN StorageStage := 450; END_IF;
    450:
      IF StoreAtTarget THEN
        IF NOT SlotBlocked THEN FaultCode := 12;
        ELSE
          SlotStates[ReservedSlot] := 2;
          SlotProduct[ReservedSlot] := PickedProduct;
          LastStoredProduct := PickedProduct;
          LastStoredSlot := ReservedSlot + 1;
          StoredProducts := StoredProducts + 1;
          RateWindow[RateIndex] := RateWindow[RateIndex] + 1;
          WindowTotal := WindowTotal + 1;
          RefreshInventory := TRUE;
          ReservedSlot := -1;
          StorageStage := 460;
        END_IF;
      END_IF;
    460:
      IF StoreAtTarget THEN
        LastRobotSeconds := DINT_TO_REAL(CycleTicks) / 100.0;
        TotalRobotTicks := TotalRobotTicks + CycleTicks;
        RobotCycles := RobotCycles + 1;
        AverageRobotSeconds := DINT_TO_REAL(TotalRobotTicks) / (100.0 * DINT_TO_REAL(RobotCycles));
        PickedProduct := 0;
        StoreLane := 0;
        StorageStage := 0;
      END_IF;
  END_CASE;
END_IF;

IF FaultCode <> 0 AND FaultCode <> PreviousFault THEN Exceptions := Exceptions + 1; END_IF;
PreviousFault := FaultCode;
(* One bucket per simulated second preserves the rolling 60-second measure. *)
SecondTicks := SecondTicks + 1;
IF SecondTicks >= 100 THEN
  SecondTicks := 0;
  RateIndex := (RateIndex + 1) MOD 60;
  WindowTotal := WindowTotal - RateWindow[RateIndex];
  RateWindow[RateIndex] := 0;
END_IF;
Throughput := DINT_TO_REAL(WindowTotal);
IF Run AND StorageStage <> 0 THEN CycleTicks := CycleTicks + 1; END_IF;
RunComplete := TruckEmpty AND DockStage = 0 AND StorageStage = 0 AND LineStage = 0
               AND ConveyorProducts = 0 AND Bin1Count + Bin2Count + Bin3Count = 0
               AND StoredProducts = InitialLoaded;
