# Darling Kingdom environmental art

The live Market Square currently uses procedural Roblox-native geometry and materials. This collection remains staged reference art for possible future use; its GLBs and textures are not imported by the normal build or private deployment. The procedural court follows the same muted green, burgundy, limestone, slate, brass, and amber palette.

![Library render of a copper-coloured birch, weeping willow, carved fountain and lantern, with individual asset and paving studies](collection.jpg)

The concept gives the island three distinct colours from a distance. The palace catches the last warm light. Dark evergreen masses frame the western forest and the northeastern ridge. Burgundy crowns punctuate the climb from the harbour to the rose garden. Keep pale stone and the clearest patch of sky around the palace axis. Reserve the warmest small highlights for places a person would stand, such as a bench, doorway or fountain rim.

The sheet is rendered from the staged mesh files. The top panel studies how the foliage, ironwork and cut stone look together in warm evening light. The lower studies show each silhouette in isolation. The height column below gives the intended in-game sizes. All specimens live outside the playable Rojo tree. [Full-size sheet](collection.jpg) · [Source catalog with file hashes and license evidence](../../art/library/catalog.json) · [Acquisition and private mobile review](intake.md)

## The starter collection

| Specimen | Intended use | Height in studs | Triangles |
| --- | --- | ---: | ---: |
| Wine birch | A pale trunk, branching dark tracery and wine-coloured sprays beside a garden approach. Use singly where the canopy meets the sky. | 27 | 4,162 |
| Garden willow | Long green sprays near a sheltered stream or bridge abutment. Leave the central arch visible. | 31 | 2,864 |
| Rose briar | Small groups at the edge of a square. Curved canes, paired leaflets and two rings of petals make it legible at avatar height. | 4 | 1,768 |
| Coastal schist | An eroded ledge with cool fracture planes and moss on its upward faces. Bed its open underside into native Terrain. | 15 | 1,549 |
| Cloister grille | A masonry and iron exemplar for future European architecture. Its recessed opening sets a depth reference for church and noble-district windows. | 14 | 732 |
| Market bench | A modest timber rest on the village side of a square. Reserve gilded ironwork for the court. | 3 | 276 |
| Vesper lantern | Six amber panes, arched tracery, scrolled supports and a brass finial. The glass reads warmly even with local lights disabled. | 11 | 2,088 |
| Palmette fountain | A fluted stone basin, two scalloped bowls and a bud finial. The curved profile reads from across the garden. This specimen is dry carved stone. | 7.2 | 3,840 |
| Court courser | A rearing bronze horse on a pale moulded plinth. Use as a single focal point at the tournament approach. | 12 | 1,849 |

## Material and lighting palette

| Finish | sRGB anchor | Application |
| --- | --- | --- |
| Laurel green | `#506750` | The main planted mass. Vary the value among species. Keep the forest cooler and denser than the village. |
| Oxblood | `#83475C` | Garden birches and petals. Cluster around a focal point, then leave a stretch of quiet green. |
| Violet slate | `#494A56` | Coastal shadows, future slate roofs and the deepest accents around openings. |
| Weathered limestone | `#C5B7AB` | Fountain bowls, kerbs, pale dressings and future palace masonry. Use moulded profiles where light can catch an edge. |
| Old brass | `#A08559` | Thin bands, finials and metal edges. A narrow highlight is enough to suggest a polished surface. |
| Amber glass | `#F8D7A0` | Lantern panes and future occupied windows. Leave the forest and cliff edges cool. |

**Paving.** The live court uses the native Cobblestone material with shallow, noncolliding fan inlays in pale and rose stone. The three tileable 512 × 512 PNGs remain staged for optional future testing. Keep the continuous collision floor and review the fan size beside an avatar before repeating it across the island.

**Architecture.** The court uses a Loire-inspired steep roofline, slender pinnacles and symmetrical garden axes from the concept. Use recessed stone tracery and limewashed walls in the noble district. Use warmer timber, plaster and shallower eaves in the village. Keep the church silhouette steeper and simpler than the palace. The Vesper lantern is a deliberate later-period accent that can repeat across districts.

**Lighting.** Begin from the island's existing late-afternoon light at 17:16 and its single coastal Atmosphere. Aim for warm lit stone against lavender-grey distance haze. Check that a dark branch is distinct against both the sea and a shaded wall. For the first private sample, use an opaque amber lantern with at most one short-range, unshadowed light near the viewer. Let the lit pane and brass carry the effect at a distance. Evaluate the scene at the phone's lowest graphics setting before adding any post-processing.

**Scale and repetition.** Keep large cliff strata aligned with the headland. Vary their overlap where the coast breaks. Place willow branches at the water and leave air under the crown. Alternate broad foliage and narrow vertical accents along approaches. Preserve the published road widths, building plots and palace sightlines. The native court uses layered geometry for hero details and mostly noncolliding decoration; imported meshes remain optional after a separate mobile review.

## Credits and changes

Quaternius made the source birch and willow trunks, bench and horse sculpture. The trunk sources come from the bare-tree variants of the Ultimate Nature Pack. This collection adds new branch sprays, painted foliage, grounded pivots and warm/cool palette variations. The bench and horse were resized and re-atlased. The GLB distribution credits Quaternius and identifies each original pack's CC0 dedication. [Distribution license table](https://github.com/trebeljahr/quaternius-showcase/blob/0128ca510d653bb04d6d1e4885bd8890b5050b4f/LICENSES.md) · [Original nature pack](https://quaternius.com/packs/ultimatenature.html) · [Original village pack](https://quaternius.com/packs/medievalvillage.html) · [Original modular dungeon pack](https://quaternius.com/packs/modulardungeon.html)

Kay Lousberg made the Dungeon Remastered gated arch under CC0. This collection retains the geometry, adjusts its scale and replaces its original 1024 px texture with palette-mapped limestone and iron. [Publisher's license](https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0/blob/b0ca9bd96a8072ab36a3a5464f00ed1e06a16d07/addons/kaykit_dungeon_remastered/Assets/LICENSE.txt)

Coastal schist adapts Poly Haven's CC0 **Coastal Cliff 01** mesh from the processed **coastalCliff** scene distributed by BabylonJS Assets contributors. This collection extracts one mesh, simplifies it from 5,824 to 1,549 triangles, changes scale and replaces the textures with the kingdom palette. Retain this credit, the source links, modification notice and the distributor's attribution license in future asset credits. [Poly Haven original](https://polyhaven.com/a/coastal_cliff_01) · [Distributor's asset-specific notice](https://github.com/BabylonJS/Assets/blob/d2928c96a2052ca2e75dc74292da4d2511d9a111/meshes/MeshBlending/license.txt) · [Distributor license](https://github.com/BabylonJS/Assets/blob/d2928c96a2052ca2e75dc74292da4d2511d9a111/LICENSE) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

The rose briar, Vesper lantern, palmette fountain, leaf artwork, colour palette and fan-sett maps were made for Darling Kingdom. Original items are marked separately in the catalog. The concept supplied by the developer guided the composition and colour choices.
