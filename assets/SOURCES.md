# Asset sources

Poly Haven albedo images are CC0. Source asset pages and files follow.

- **concrete** [asset page](https://polyhaven.com/a/concrete_floor_02) · [1K albedo](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/concrete_floor_02/concrete_floor_02_diff_1k.jpg)
- **road** [asset page](https://polyhaven.com/a/asphalt_02) · [1K albedo](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_02/asphalt_02_diff_1k.jpg)
- **brick** [asset page](https://polyhaven.com/a/brick_wall_001) · [1K albedo](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/brick_wall_001/brick_wall_001_diffuse_1k.jpg)
- **wood** [asset page](https://polyhaven.com/a/wood_planks_grey) · [1K albedo](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/wood_planks_grey/wood_planks_grey_diff_1k.jpg)
- **earth** [asset page](https://polyhaven.com/a/forest_floor) · [1K albedo](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/forest_floor/forest_floor_diff_1k.jpg)
- **metal** [asset page](https://polyhaven.com/a/corrugated_iron_02) · [1K albedo](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/corrugated_iron_02/corrugated_iron_02_diff_1k.jpg)

Except for the CC0 model entries below, meshes, signs, generated textures and synthesized audio in this project are original to this project.

## CC0 props

Original unmodified mesh geometry from Poly Haven, repacked as GLB with 512 px textures.

- [metal_toolbox](https://polyhaven.com/a/metal_toolbox) · [source glTF](https://dl.polyhaven.org/file/ph-assets/Models/gltf/1k/metal_toolbox/metal_toolbox_1k.gltf)
- [metal_trash_can](https://polyhaven.com/a/metal_trash_can) · [source glTF](https://dl.polyhaven.org/file/ph-assets/Models/gltf/1k/metal_trash_can/metal_trash_can_1k.gltf)
- [oil_tin](https://polyhaven.com/a/oil_tin) · [source glTF](https://dl.polyhaven.org/file/ph-assets/Models/gltf/1k/oil_tin/oil_tin_1k.gltf)
- [industrial_wall_lamp](https://polyhaven.com/a/industrial_wall_lamp) · [source glTF](https://dl.polyhaven.org/file/ph-assets/Models/gltf/1k/industrial_wall_lamp/industrial_wall_lamp_1k.gltf)
- [wooden_crate_01](https://polyhaven.com/a/wooden_crate_01) · [source glTF](https://dl.polyhaven.org/file/ph-assets/Models/gltf/1k/wooden_crate_01/wooden_crate_01_1k.gltf)

Poly Haven licenses these assets under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
The corresponding asset pages list contributors and previews. The standalone
build uses Godot, whose license and third-party notices accompany the app.

## Remaining art work

The majority of the library consists of modular original Godot scenes. Their
silhouettes and materials are designed for the current low-poly art direction.
The scanned props are set dressing highlights. Assets still worth commissioning
or sourcing for a more realistic production build include an animated deer and
human character, a period truck dashboard with rigged instruments and mirrors,
a detailed town storefront kit, branching conifer meshes with foliage LODs, and
custom motel, diner kitchen and warehouse assets. The sound library currently
uses generated ambience, so real vehicle and field recordings would broaden it.

The `FreightTruckBody.glb` mesh and weathered red paint texture are original.
The body was authored in Blender and combines tapered and bevelled panels,
recessed wheel hubs and grille, cab fittings, and ribbed cargo siding.

The HeritageWheel, InstrumentPod, CabFittings, CascadesFir, ShiftLead, Mechanic,
Dispatcher and FieldHand GLBs were modeled for Night Haul in Blender. The
instrument print uses the CC0 wood image above and rasterized DejaVu Sans
Bold lettering. No font file is bundled.

The three instrumental radio loops (velvet.ogg, spurs.ogg, drift.ogg) were
generated for Night Haul with OpenAI Sound, then loudness-normalized and
encoded as Ogg Vorbis. The checkerboard uses the existing CC0 tile texture.
The revised character models and modular diner props were made for this project.

The seated Guest models, ChannelBooth and MirrorMounts are original Blender
meshes for this project. The supper-room furnishings, facade, glass lamp
and gingham shaders are original. The supplied photos guided the design.
No photos or third-party restaurant logos are embedded.

## Moonlight Diner

The project owner supplied MoonlightDiner.blend for use in this game.
No separate license was supplied. The GLBs in models/moonlight derive
from that file at one metre per Blender unit. Repeated booths share a
single mesh. The lettering was converted to geometry. The lighting,
wood finish and tablecloth were adapted for Godot. The presentation
ground, parking stripes and cameras were excluded in favor of the
game's existing forecourt and camera.
