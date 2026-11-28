# Darling Kingdom island layout

Phase 1A and 1B establish terrain, roads, bridges, district reservations, and basic landscaping. The island map supplied for this phase guided the palace axis, southern harbour, western woodland and church, eastern tournament grounds, and northeast summit. Building footprints below are graded reservations marked with low survey stones.

![Offline map generated from the island heightfield, roads, and reservations](island-layout.png)

The offline preview uses the refined heightfield and exported world geometry. It captures the coastline and terrain cuts, while the route overlay identifies the planned paths. It shows layout and relief. Roblox terrain shading, materials, streaming and avatar traversal are still to be checked on a private build.

## Datum and extent

Coordinates use Roblox studs. **+X east, +Z south, +Y up.** Sea level is **Y = 0**. The irregular shoreline is contained within **X −1,280 to +1,280** and **Z −1,344 to +1,344**, a **2,560 × 2,688** envelope. Native water extends beyond the coast. The heightfield blends shallow southern coves into variable-width rock shelves and coastal bluffs. Broad inland slopes and wider drainage banks shape the transitions between the district terraces, western creek, eastern ravine, and Mage Hill.

| District | X bounds | Z bounds | Target ground Y | Key reservations |
| --- | ---: | ---: | ---: | --- |
| Royal Palace | −400 to 400 | −340 to 180 | 112–120 | Palace **512 × 288** at X/Z **(0, −104)**, Y **116**. Forecourt **224 × 112** at **(0, 112)**, Y **112**. |
| Rose Garden | −336 to 336 | −860 to −340 | 120–140 | **480 × 360** at **(0, −635)**, Y **132**, immediately north of the palace precinct. |
| Commoner Village | −420 to 600 | 410 to 1,060 | 30–54 | **1,020 × 650** reservation, including market, lookout, event lawn, carriage court, and future building lots. |
| Forbidden Forest | −1,080 to −460 | 440 to 1,050 | 28–78 | Woodland west of the village, with a creek bridge on the carriage network and a separate **8-stud** trail from the forest gate. |
| Noble District | −390 to 545 | 205 to 390 | 72–92 | **144 × 112** square at **(0, 304)**, Y **80**; four **80 × 60** future residences. |
| Church | −1,080 to −650 | −570 to 130 | 92–104 | **176 × 112** footprint at **(−865, −317)**, Y **98**; forecourt at **(−865, −166)**, Y **96**. |
| Mage Tower | 720 to 1,070 | −1,020 to −610 | 184–200 | **96 × 96** footprint at **(893, −884)**, Y **192**; **160 × 160** summit apron at the same grade. |
| Tournament Grounds | 665 to 1,135 | −60 to 405 | 72–88 | **320 × 200** event field at **(854, 62)**, Y **80**, with a separate turnaround to its south. |
| Harbour | −440 to 520 | 1,096 to 1,344 | 8–18 | **640 × 56** quay at **(40, 1,280)** and **144 × 96** arrival square at **(0, 1,204)**, both Y **12**. |

Elevation bands describe the district benches. Engineered roads, terrain transitions, creeks and ravines locally depart from those bands. The Noble District ends at **Z 390**, leaving a **20-stud** separation before the expanded village begins. The harbour starts at **Z 1,096**, leaving **36 studs** beyond the village. The village's western boundary and forest's eastern boundary enclose a **40-stud** planning gap for the creek, bridge, and adjacent buffers.

## Village streets and open space

- **Spawn:** neutral Roblox spawn on the Market Square at **X −48, Z 800**, at approximately **Y 48**. The market is **160 × 120**, centred at **(0, 780)**.
- **Future building plots:** **10 shops** at **48 × 64**, **12 residences** at **64 × 76**, and **3 public buildings** at **98 × 78**. Plot boundaries stay outside road corridors, with an additional tested two-stud margin. Together with the Noble District's four reservations, there are **29** future building lots.
- **Open spaces:** **128 × 96** village event lawn at **(231, 634)**, Y **51**; **94 × 72** carriage parking apron at **(455, 780)**, Y **48**, with marked bays; **92 × 88** south turnaround at **(0, 952)**, Y **39**. The tournament turnaround is **98 × 88** at **(890, 221)**, Y **80**.
- **Palace sightlines:** the Market Square **(0, 780, ground Y 48)** and Village Overlook **(0, 472, ground Y 54)** look along the central axis toward a future upper palace frontage at **X 0, Z −104, Y 170**. Heightfield cuts, route surfaces and pad levels clear those sightlines in the planning checks. Keep tall future objects out of the axis. The palace volume itself remains reserved for future work.

## Circulation and production

| Route class | Width |
| --- | --- |
| Primary | **30** clear carriageway, **8** sidewalk and **4** verge on each side. **54** overall. |
| District | **22** clear carriageway, **6** sidewalk and **3** verge on each side. **40** overall. |
| Separate pedestrian | **12** path, **6** alley, or **8** forest trail. |
| Bridges | West deck **96**, between **X −487 and −391 at Z 780, Y 45**. East deck **104**, between **X 548 and 652 at Z 304, Y 80**. Both use the district-road section plus parapets. |

The **34** routes use rounded turns, eased grades at junctions, continuous overlapping panels, and separate sidewalks on carriage routes. The steepest designed carriage grade is **7.33%**, below the **8%** cap. The main harbour-to-palace walk measures about **1,840 studs** via the expanded village and the two graded climbs. That is about **115 seconds** at 16 studs per second, before stops. The west carriage road makes a loop to the royal precinct through the forest bridge and Church Terrace. The eastern bridge carries traffic to the tournament approach. Mage Ascent gains **68 studs** over approximately **1,248 studs**.

The layout source stores every coordinate in one file. The build packages anchored road, bridge, plaza, survey stone, and landscaping models with the place. The market floor persists while the rest streams. The server writes native four-stud Terrain in **128 × 128** horizontal tiles once per session, starting near the village. Roblox uses standard avatar spawning while the terrain loads. The roadside surfaces use muted limestone and cobblestone. Native wedges, exposed wooden branches, darker lower foliage, briars, and slate outcrops form the green and burgundy landscape. A late-afternoon light and muted coastal haze keep the roads legible. Terrain clearance follows the exported surfaces, with a **7-stud halo** and **4.5-stud cut** behind the paving. Instance streaming uses a **128-stud minimum** and **320-stud target**. The generated model has **3,328 anchored parts** across the island, within the existing 3,500-part budget. Device performance still needs a private Roblox playtest. [Coordinate source](../src/server/Config/IslandLayout.luau)
