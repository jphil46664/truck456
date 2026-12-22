# Night Haul 3D

Godot 4.7 desktop prototype. Import project.godot, then press F5.

## Drive the district

Start on Pine Highway. Use the paper map (M) and signs to find the depot.
Turn at Mill Road for the fields and town via Meadow Road. Alder Street
returns to Pine Highway. School Lane connects back midway.

- W/S accelerate and reverse, A/D steer, Space brakes.
- E enters/exits a stopped truck or interacts at a nearby spot.
- Walk with WASD, hold Shift to run, F toggles the flashlight.
- R tunes the music radio, V mutes it. CB is a separate channel.
- 1 and 2 answer CB messages while driving. Calls are text with an audio squelch.
- T previews the next weather mode. Weather also cycles during the drive.
- Esc releases the mouse, click the game to capture it again.

## Make it yours

| File | Purpose |
| --- | --- |
| project.godot | Startup scene, resolution and renderer |
| world.tscn | Main scene and CustomScenery node for your assets |
| world.gd | Cab, driving, walking, interaction, diner, fuel, depot and music |
| area.json | Road endpoints and names, paper map landmarks, deer crossings and CB lines |
| district.gd | Roads, scenery, traffic, deer, CB, weather and ambience |
| atlas.gd | Paper map drawing and rain overlay |
| content.json | Placeholder stop dialogue and music station names |
| export_presets.cfg | macOS export configuration |

Road endpoints in area.json are [X,Z]. Roads are axis-aligned. Negative Z is
north on the paper map. Map landmarks are labels. To physically move the diner
or depot too, update build_route in world.gd. Traffic currently follows four
scripted lane paths in build_traffic in district.gd. If changing a road there,
adjust its traffic paths and junction signs as needed.

Add visible, editable objects under CustomScenery in the Godot editor. The demo
scenery is generated at launch. Give buildings StaticBody3D collision shapes
if you want them to block the player. Keep your artwork in an assets folder
and commit its source files and Godot UID files. Ignore the .godot cache and builds.

## Work together on GitHub

Keep the desktop project on the desktop-3d branch of truck456. Pull the latest
commit before opening Godot. After saving a change, review the files, commit,
and push with GitHub Desktop. For a larger change, branch from desktop-3d and
open a pull request against desktop-3d. Share the branch or PR link and describe
what you want the new feature to do. Changes to desktop-3d are separate from
the older browser game on gh-pages.
