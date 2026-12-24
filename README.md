# Night Haul 3D — Port Alder district

A first-person night freight run. The job still takes you from Pine Highway to
Port Alder Freight, with Moonlight Diner, fuel, a hitchhiker, traffic, deer, music,
CB replies and changing weather. This expansion adds optional stops, shortcuts
and small details to examine. There is no new authored crime plot.

## Play

Import `project.godot` in Godot 4.7 and press **F5**. To explore the whole district,
take the Mill Road turnoff after the diner and follow Meadow Road through the
farms and Alder Crossing. Sawmill Spur leads to the mill and reservoir.
Old Mill Grade reconnects to Alder Street. You can also stay on Pine Highway
or cut back via School Lane.

| Key | Action |
| --- | --- |
| Mouse | Look |
| W/S / A/D | Accelerate or reverse / steer. WASD walks when on foot. |
| Space | Brake |
| E | Enter or exit a stopped truck, talk to someone, use a stop, or inspect a nearby object |
| M | Open the area map. Road signs are your reference. |
| Shift / F | Run / flashlight |
| R / V | Show presets and click a station / mute music |
| 1 / 2 | Answer a CB call while driving |
| T | Cycle the weather for preview |
| Esc | Release the cursor. Click to recapture. |

## See the roads in the editor

Open `world.tscn`, select **RoadLayoutPreview**, and click **Preview** in the
3D viewport. This uses a daylight overhead camera. Leave Preview to continue
editing. To work on one road in detail, open `areas/road_network.tscn`, expand
a named road, select **Asphalt**, and use **Frame Selection** (F in the
3D viewport). The road scene spans over two kilometers.

If Godot reports a missing `.ctex` after pulling texture import changes,
close the project, move its local `.godot` cache aside, and reopen it to
reimport the assets. The source scenes, images and scripts are outside that cache.

## Edit in Godot

- `world.tscn` composes the district. Each child under the root points to a source
  scene under `areas/`. Open an area scene directly to move its doors, walls,
  light fixtures, furniture and markers. Read the scene name in the Inspector
  before editing an instance. Edit the prop source to change every instance,
  or enable Editable Children if you need an override on one instance.
- `areas/road_network.tscn` holds the terrain, roads, painted lines and signage.
  `area.json` holds the separate map plans, CB lines, lanes and deer spawn
  coordinates. After relocating a junction, update its matching entries in the
  JSON. Positions use meters and `[X,Z]`, with negative Z pointing north.
- `assets/props/` contains reusable PackedScenes for furniture, doors, lights,
  signage, vegetation, vehicles and more. `assets/models/` contains imported
  GLBs. `assets/materials/` holds shared materials.
- For an inspectable object, create a Marker3D, put it in the
  `interaction_points` group, give it a unique node name, and add string metadata
  named `answer`. Put the marker within reach of where the player stands.
  The built-in diner, fuel, passenger and depot markers have fixed names used
  by the interaction logic.
- Adjust max truck speed, fuel consumption, and reach on the scene root in the
  Inspector. Change lamp energy or range on a light node. `content.json` still
  contains conversation choices and station names.
- `world.gd` manages drive, walk and stop interactions. `district.gd` manages traffic,
  deer, audio and weather. `atlas.gd` draws the paper map and rain. These scripts
  do not generate or overwrite the area scenes.
- The previous PDF guide in `docs/` covers the earlier prototype. Use this README
  for the current scene layout.

Use GitHub Desktop to fetch and switch branches, edit in Godot, then commit and
push your scenes. Keep `.godot/` and exported builds out of Git. For collaboration,
branch from the latest agreed desktop commit and review larger changes in pull
requests. The existing browser demo on `gh-pages` has its own files.

## Build and validate

The project uses Godot 4.7 Compatibility. Install matching export templates,
then use the macOS or Web presets in Project → Export. The Web preset disables
threads and GDExtensions, so it can be served by static hosting without
cross-origin isolation. Serve the full exported directory over HTTP. Click the
game canvas once to enable pointer lock and audio.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/district_smoke.gd
godot --headless --path . --export-release Web /absolute/export/folder/index.html
```

All area scenes are instanced at load. Shared textures, simple collisions,
a short camera range, fog, and distance cutoffs on foliage limit rendering
cost. Profile on target hardware before increasing light counts or draw
distances. See [asset sources](assets/SOURCES.md) for licenses.

### Cab, film and residents

Open `assets/props/FreightTruck.tscn` to position the wheel, fittings and cluster.
The dial artwork in `assets/textures/Cluster.png` shares its layout with the
needle pivots. Keep the node names when replacing the meshes. Speed and fuel
reflect gameplay. RPM approximates shifts, temperature is decorative, and
the radio cursor follows the three stations. The wipers are stationary.
Press **R** or aim the center dot at the cab radio and click. Choose a frequency
with the mouse. The vehicle continues moving and you can steer and brake.
Use **R** or **Esc** to cancel. Replace the three one-minute Ogg Vorbis tracks
in `assets/audio` using the same filenames (velvet, spurs and drift).
The station titles are in `content.json`. Press **T** to preview rain or a storm.
`windshield.gdshader` runs on the truck's RainOnGlass mesh. Roof and canopy
meshes in the district suppress rain underneath them.

Select FreightRoute in `world.tscn` and set **Film Strength** to zero for a
clean image. The effect applies beneath the text interface. The environment
uses the NovemberSky resource for the twilight gradient.

People are placed directly in each area. Select a character and change
**Activity** or **Sway Degrees**. Their poses and held props are controlled
by `resident.gd`. They work in place. The GLBs have separate Portrait,
WorkingArm, Forearm and FreeArm meshes.

To edit a conversation, open `content.json` and find `locals`. Each entry
contains a name, greeting and pairs of player questions and replies.
Keep each key identical to its scene node name. Ruth uses the key `diner`
and a marker in front of the counter. Move that marker with the counter.
The hitchhiker and freight receipt retain their separate interactions.
The dialogue panel is designed for two short choices at a time.

Open `areas/moonlight_diner.tscn` to edit the 14 × 8 m building, entry
hinge, wall colliders, counter and seven booth instances. The front wall
is at local Z = 0, with the entrance at X = 2.4 m. The floor is 3 cm
above the forecourt. The red door opens on approach. Set the approach
distance and swing speed on EntryHinge. The imported GLBs require no
Blender installation. The parent stop keeps its existing path and node
name to preserve references in the district.

Open `areas/fir_belt.tscn` to move or remove forest stands. Each stand batches
trees in a MultiMesh with a 245 m visibility range. These are scenery without
collision. Use individual Pine scenes for precise placements.

### Moonlight Diner booths

Walk up the aisle and point the center dot at a guest's face. Press **E**
when their name appears. Looking down at the newspaper lets you inspect
it separately. Ruth still works the counter and Cal uses the telephone.

Open `areas/star_diner.tscn` to select Mara, Ed, Wes or
June. Keep the node names in sync with the keys in `content.json` under
`locals`. Their seated meshes include bent legs and use a floor offset of
−0.232 m. Keep **Seated** enabled for these four characters.

Edit `assets/props/MoonlightBooth.tscn` to change the seating, table
collision, gingham or pendant lighting across all seven booths.
The models in `assets/models/moonlight` are grouped by component.
The older Star Diner props remain available for reuse.
Open GuestParking to move parked vehicles together with their colliders.
FreightTruck includes MirrorBrackets for both sides of the cab.
