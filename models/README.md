# Boss workshop

The 3D boss models for Rail Dash are made here, in Godot 4.8. The game itself is still `index.html`, one folder up.

**Look at the bosses:** open Godot, choose Import, pick `project.godot` in this folder, then press F5. The left and right arrow keys switch boss.

**Change a boss:** each boss has its own file in `scripts/`, for example `scripts/molgrath.gd`. Each line adds one shape: where it goes, how big it is, and its colour. After a change, rebuild from the main folder:

    godot --headless --path models --script scripts/make_bosses.gd

That saves new `.glb` files in `glb/` and also puts the new models into `index.html`.

| File | What it does |
|---|---|
| `scripts/sculpt.gd` | the toolbox: clay shapes, spikes, pipes, metal plates |
| `scripts/molgrath.gd`, `scyrus.gd`, `conductor.gd` | the shapes that make up each boss |
| `scripts/make_bosses.gd` | builds everything and packs it into the game |
| `gallery.tscn` | the showroom you see when you press F5 |
| `scripts/pack_gashadokuro.py` | puts Gashadokuro's bones into the game |

**Gashadokuro is different:** his bones were sculpted for his own preview page, so `make_bosses.gd` does not build him and he is not in the showroom. His bones come from `gasha-bones.json` in the Gashadokuro project files. To pack them again, run this from the main folder:

    python3 models/scripts/pack_gashadokuro.py path/to/gasha-bones.json
