# HyTek Sortation - Modified Section 6.1.1

This standalone Open Industry Project folder contains the linked warehouse layout, the initial truck load, the PLC program and the project tests. It opens as **HyTek Sortation - Modified 6.1.1**.

## Open and run

1. In Chrome or Edge, press **Ctrl+Shift+P** in the OIP editor to open the command palette. Choose **Link Project Folder**, select this folder, and grant folder access. Use **Reconnect** if OIP requests access again after a reload. On desktop, choose **Open Project Folder** from the **File** menu.
2. Press **Play**, then use the green **START** button on the dock-side operator cabinet. In editor mode, select the button and press **C**. In walk mode, aim at the button and press **E**.
3. After the two-second startup delay, follow products from the open trailer door to the sorter and then to the rack aisles. The dashboard is beside the operator cabinet. The speed menu offers accelerated playback for the full truck load.
4. To resume after an emergency stop, release the mushroom button, press **RESET**, then press **START**. For a fault, first clear its cause. The controlled sequence retains the staged product, grip and storage reservation.

Use the **Watch** panel for complete live I/O. Start with `OperatorState`, `FaultCode`, `InductedProduct`, `PickedProduct`, `LastStoredProduct`, `LastStoredSlot`, `TotesTransferred`, `StoredProducts`, `OccupiedLocations`, `Throughput` and `RunComplete`. The board shows load inventory, conveyor and gripped-product counts, each lane total and container count, actual main-conveyor speed, the rolling 60-second throughput, robot actions, the fault code, and scan/diverter/blade signals.

## Configure the load and operating values

The default load has 30 physical objects, six of each of the three carton sizes, six upright cylinders and six stepped parcels. Edit [truck-load.json](config/truck-load.json) and run the inventory tool from this folder while the simulation is stopped.

```powershell
node tools/configure-load.mjs
```

The tool lays out the selected products in the parked trailer and updates the PLC's slot count and payload table. It accepts up to 30 positions. Cartons can be 0.20 to 0.37 m wide and long and 0.16 to 0.57 m high. The cylinder and stepped shapes have fixed geometry. Configured masses range from 0.5 to 12 kg. The acceptance tests describe the provided 30-product recipe.

PLC recipe inputs are `SpeedSetting` (0.35 to 1.50 m/s), `SmallHeight` and `MediumHeight` (metres), `SmallHold`, `MediumHold` and `LargeHold` (times), and `Capacity1` through `Capacity3` (one or two products per indexed container). Set defaults in [program.st](plc/program.st). `ConveyorAvailable` gates induction and conveyance. `StoragePermit` inhibits new storage picks and lets an active placement finish.

## Equipment and routing

- The dock robot reaches through the trailer opening along telescoping rails, measures the selected product's top, closes its gripper and waits for grip feedback. The PLC issues each motion command and waits for position feedback. The loader waits for open trailer doors, an extended unloading belt and a clear drop position. It sets the product onto the powered telescopic belt, which feeds the roller induction table. Every product on the shared line has a truck-slot identity.
- A photo eye starts the scan. The separate range sensor measures top height above the deck. Two physical pushers send small and medium products to their lanes. Large products continue around the 90-degree roller bend. The three `PackingLane` instances verify blade travel, hold for the recipe time, wait for space, and confirm product entry and eye clearance before counting. Each powered container has two physical buffer positions and a pickup sensor.
- The **Cartesian XYZ gantry** measures accessible cargo at the powered bin pickup point, grips it with vacuum, and lifts before any cross or aisle movement. It lowers and releases into an indexed storage tote. Presence sensors confirm the tote and product before OIP secures them as a single load.
- The **AS/RS stacker** approaches the selected tote from its aisle, inserts its fork tines through the underside clearance, lifts, and retracts before travelling. It checks its reserved shelf on approach, inserts the load horizontally, and waits for the rack monitor to confirm placement. One overhead rail system serves all four aisles.
- The 120 rack locations are four aisles with ten bays and three levels each. Allocation scores positions by horizontal distance and shelf height, with a preference for aisle 1, 2 or 3 according to lane. Aisle 4 is available for overflow. `SlotStates` records empty (0), reserved (1) and occupied (2). Each container uses a two-item FIFO. `SlotProduct` stores the truck-slot identity after physical placement is confirmed. Address numbering is aisle first, then level, then bay, with `LastStoredSlot` reported as 1 through 120.

## PLC and I/O

[Project manifest](project.json) loads the truck declarations, `SlotOccupied`, `PackingLane`, and the main program in order. The project uses a 10 ms PLC task and 100 Hz physics.

[The I/O map](config/io-map.csv) lists the declared inputs and outputs, field devices and PRD addresses. The PDF supplies address examples for eleven named signals in section 9.3. Those addresses were preserved. The complete 37-tag table and the separately referenced HyTek source programs were absent from the supplied files. The rest of the wiring uses named OIP tags. The base project supplied the working sorting layout, sensor positions, actuators and Structured Text sequence.

| Fault | Indication |
|---|---|
| 2 | Too many products in the conveyor tracking area |
| 3 | Out-of-range or missing measurement |
| 4 | Conveyor jam or transit timeout |
| 5 | Diverter travel mismatch |
| 6 | Blade travel or packing clearance timeout |
| 7 | Collection container missing |
| 8 | Grip or pickup confirmation failed |
| 9 | Robot motion timeout or drive error |
| 10 | Reserved rack location became occupied |
| 11 | Incompatible load or unresolved truck inventory |
| 12 | Rack placement could not be confirmed |
| 13 | Product tracking or FIFO inconsistency |

## Robotics axes

| Equipment | Working motion | Validation feedback |
|---|---|---|
| Inbound trailer | Two rear door hinges, each through 112 degrees | `TrailerReady` |
| Unloading belt | 0.45 m upstream telescope stroke and variable-speed deck | `UnloadActual`, `UnloadReady`, `UnloadLoaded`, `UnloadFault` |
| Cartesian gantry | X 2.15 to 7.10 m, Y 0.75 to 3.92 m, Z 0.62 to 12.22 m, relative to the installed origin | Three axis positions, range, grip and interlock fault |
| AS/RS stacker | Cross travel 3.30 to 18.90 m, lift 0.75 to 3.92 m, aisle travel 0.62 to 12.22 m, fork 0 to 1.15 m | Four axis positions, in-position, fork load, fault and rack occupancy |

Use the `gripWidth` gantry parameter to tune the vacuum capture volume. The gantry inhibits low horizontal travel. The stacker requires its fork to retract before horizontal travel. The PLC verifies grip and handoff before advancing and latches motion faults until Reset and Start.

## Build and test

The project loads in OIP without a separate build. The reusable machines and storage hardware appear under **HyTek Custom Robotics**. The project carries adapted GLBs, the original downloads, their licences and an [asset source manifest](asset-sources.json). The Vinish.Dev gantry and tote geometry is reused under CC BY 4.0. The other external geometry is CC0. Motion and attachment logic runs in the OIP Part SDK.

Each run starts with up to 30 products in the parked inbound trailer and 30 empty totes in a five-by-six induction station. Stop and Play reset the scene to that authored state. The rack system manages 120 addresses, with one tote per address. This sequence implements put-away. The optional delta handler and SCARA orienter are outside the material flow.

The AS/RS mechanism is an OIP assembly built around a licensed fork model. The supplied stacker-crane repository did not provide licensed importable geometry for a complete machine. The source gantry is a static GLB. The project defines its working axes, guard geometry and pickup volume in OIP. See [asset-sources.json](asset-sources.json) for the sources screened, original sizes and adaptations. For command-line verification, use Node.js 24 LTS and an [Open Industry Project checkout](https://github.com/Open-Industry-Project/Open-Industry-Project) at commit `76cfe2c630348d6ffd2062b9a001f662ac3bec95`. From the OIP checkout, run the commands below with the absolute path to this folder.

```powershell
npm ci
npm run check-st -- "<project-folder>"
npm run validate-project -- "<project-folder>" --strict
npm run check-wiring -- "<project-folder>" --strict
npm run check-layout -- "<project-folder>"
npm run test-project -- "<project-folder>" --jobs 2
```

In the editor, search for **Run Project Tests** in the command palette. See [test results](TEST_RESULTS.md) for the acceptance scenarios.

## Simulation limits

The PLC tracks one product on the shared sorter at a time. The rack crane and the sorter can operate independently through the buffers. The crane models and parcel geometry use simple parametric OIP parts. Carry paths are constrained to staged clearances and confirmed by position and grip feedback. The scene does not implement general collision planning, arbitrary manual product tracing, physical PLC safety certification, or the PRD's separate retrieval workflow. Payload validation uses the mass assigned to each truck slot. Product class is based on height. Dock and shelf mechanisms are validated against this simulated layout and supported recipe.

To run a physical placement test at each rack address against the project's stacker, tote and rack packages, run this command from the project folder.

```powershell
node tools/verify-rack-reachability.mjs "<OIP checkout>"
```

Each address test starts with a 12 kg carton, transfers it in a 0.60 m tote, and checks both the measured shelf occupancy and the two bodies in the addressed slot. See [TEST_RESULTS.md](TEST_RESULTS.md) for the verification record.
