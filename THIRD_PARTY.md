# Third-party assets / Üçüncü taraf içerikler

The MIT license covers the code only. These files keep their own licenses.

| Files | Source | License |
| --- | --- | --- |
| `game/assets/heritage/*.jpg` | 36 Wikimedia Commons photographs, credited one by one in [CREDITS.md](game/assets/heritage/CREDITS.md) | Mostly CC BY-SA 4.0; also CC BY-SA 2.0/2.5, CC BY 2.0 and CC0 |
| `game/assets/asphalt_02*`, `brick_wall_001*`, `concrete_layers_02*`, `white_plaster_rough_02*`, `sandstone_blocks_08*`, `clay_roof_tiles_02*`, `cobblestone_floor_01*`, `grass_ground*`, `sky.hdr` | Poly Haven, see [sources.json](game/assets/sources.json) | CC0 |
| `game/edirne_layout.json`, `game/edirne_height.bin` | Edirne streets and rivers © OpenStreetMap contributors, reshaped for the game with `tools/make_edirne_layout.py` | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| `game/provinces.json` | Province outlines © OpenStreetMap contributors, GeoJSON by [Cihad Turhan](https://github.com/cihadturhan/tr-geojson), simplified with `tools/make_provinces.py` | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| `game/addons/terrain_3d` | [Terrain3D 1.1.0](https://github.com/TokisanGames/Terrain3D), desktop libraries only | MIT |
| `game/addons/sky_3d` | [Sky3D 2.1.0](https://github.com/TokisanGames/Sky3D) | MIT; Milky Way panorama by [ESO/S. Brunier](https://www.eso.org/public/images/eso0932a/), CC BY 4.0, used in original and modified forms |
| Godot Engine (downloaded separately) | https://godotengine.org | MIT |

Screenshots in `docs/` that show the Selimiye dome or window and the Bayezid II dome contain parts of the CC BY-SA 4.0 photographs `selimiye-dome-1.jpg`, `selimiye-inside-1.jpg` (Dosseman) and `bayezid-inside-4.jpg` (Dosseman). Those screenshots are shared under CC BY-SA 4.0.

Not included in this repository:

- Voice-over files. They were generated with an online text-to-speech service whose redistribution terms are unclear. Without them the guided tours run as timed subtitles.
- The old CarConcept model, which the game no longer uses. It is still listed in `sources.json` as a historical record.

Togg and T10X are trademarks of their owner. The in-game car was modelled from public images for this project. The project is not affiliated with or endorsed by Togg.
