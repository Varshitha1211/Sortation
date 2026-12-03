# External robotics verification

The test runs used OIP commit `76cfe2c630348d6ffd2062b9a001f662ac3bec95`, with the project's 100 Hz physics and 10 ms PLC scan. The external assets, provenance and legal terms are in [asset-sources.json](asset-sources.json) and [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt).

## Full warehouse run

| Check | Result |
|---|---|
| Packages, project structure, layout seating and PLC wiring | Passed OIP validators |
| GLB load and dimensions | All 11 embedded GLBs for the new equipment decoded with the same Three.js GLTFLoader and Meshopt decoder used by OIP |
| Initial inventory | 30 truck products and 30 empty storage totes |
| Sorting | 6 small, 12 medium, 12 large |
| Storage | 30 loaded totes in 30 confirmed locations, across all three rack levels |
| Conservation | 60 cargo bodies throughout the run, all present in the racks at the end |
| Storage finish | Last tote confirmed at 856.20 simulated seconds, complete at 858.15 seconds |
| Faults | FaultCode remained 0 throughout the complete 1,100-second run |

OIP reported parcels paused on powered lanes while blade stops held them for packing. All parcels cleared those holds and went into storage.

## Component and fault tests

| Test | Outcome |
|---|---|
| Trailer and revolute doors | Parked cargo remained on the physical deck, the two rear doors reported closed and open at their tested hinge angles |
| Telescopic belt | Reached 0.45 m extension, detected the parcel, drove it onto roller induction and signalled an out-of-range command |
| Cartesian gantry | Three independent joints reached their commands and the vacuum grip lifted and placed a physical parcel in its tote |
| Fork stacker and tote induction | Captured the tote and its parcel, held it in travel, released and measured both bodies on the addressed shelf |
| Rack address sweep | 120 of 120 passed, each with an independent loaded 0.60 m tote carrying a 0.57 m, 12 kg carton |
| Project regression tests | 17 scenarios passed, including the two new handoff and extension recovery tests |

The project suite also checks conveyor availability, product spacing, invalid height, physical jam recovery, the two diverters and blade-stop sequence, a missing container, grip retry, axis timeout, shelf occupancy changes, rack-full recovery, two-product buffering and stop/restart. The rack-full fixture overrides the bitmap tags to simulate capacity. It verifies that a loaded tote physically reaches the first freed slot before those overridden tags could interfere with placement confirmation.

Use **Run Project Tests** in OIP for the project scenarios. Run [verify-rack-reachability.mjs](tools/verify-rack-reachability.mjs) with the OIP checkout path for the 120-address physical sweep.

## Scope

The line starts with a parked trailer, the authored truck products and a batch of empty totes already in their nests. The simulation implements put-away. The optional delta and SCARA machines were omitted. The AS/RS stacker is a working OIP rig that incorporates reusable external fork geometry. The screened complete stacker asset had no verified geometry licence.
