FUNCTION SlotOccupied : BOOL
VAR_INPUT
  Bitmap : DINT;
  BitWeight : DINT;
END_VAR
SlotOccupied := ((Bitmap / BitWeight) MOD 2) <> 0;
END_FUNCTION
