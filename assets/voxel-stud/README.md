# Mold Evolution voxel stud assets

The Blender rebuild covers the 209 model IDs in the asset manifest. Each category folder has an editable Blender file, a gallery scene, individual asset scenes, and individual GLB exports. The hub review file links to the category Blender files. Keep the folders next to the review file when moving it.

The Blender scene picker opens any individual model or the category gallery. Use **Home** to frame the gallery.

The redraw uses the existing mesh recipes as source shapes. Larger surfaces have stepped voxel geometry and square studs. Small features such as irises, cracks, and narrow trim use finer geometry to keep the original designs readable. The hub retains its amber petri dish, giant colonies, and station lineup. Its main paths and square checkerboard are authored in the floor mesh.

## Studio

`MoldEvolution-Voxel-Stud-Playtest.rbxl` is the separate local playtest built from the compact Visual Playtest. It contains all 209 rebuilt model IDs. In Studio Play, the compact hub floor and all 20 arena floors were present, representative meshes and textures loaded, and the Bread Box gate opened and entered the fight with seven enemies.

The `Studio Import` folder contains GLB batches and an index listing their asset IDs. Start with a copy of the existing Studio place that has your gameplay setup. Import the batches into Workspace with the models and textures enabled and their hierarchy preserved. Run `assets/_kit/install_assets.luau` in Studio's Command Bar after each batch to file the models under their existing IDs, set their pivots, and set their collision flags. The hub floor includes an extra marker so the updated WorldService knows to use the Blender-authored paths.

Studio's local EditableMesh preview can display the models in an edit session. A separate Play session strips that temporary mesh content. Studio's standard importer creates the child mesh and texture IDs even when "Upload to Roblox" is cleared for the enclosing Model.

## Rebuild locally

From the repo root, with Blender on your PATH:

```powershell
$categories = 'mold','spore','unit','egg','training_object','zone_portal','zone_arena','hub'
foreach ($category in $categories) {
    blender -b --python-exit-code 1 --python assets/_kit/voxel_stud.py -- --category $category --out "assets/voxel-stud/$category" --preview
    if ($LASTEXITCODE) { throw "Blender failed to build $category" }
}
blender -b --python-exit-code 1 --python assets/_kit/voxel_review.py -- --out assets/voxel-stud
blender -b --python-exit-code 1 --python assets/_kit/voxel_review.py -- --out assets/voxel-stud --pack
```

The compact hub in the Studio playtest uses the 136-stud floor and four-tier mold ladder. To reproduce that viewer:

```powershell
blender -b --python-exit-code 1 --python assets/_kit/voxel_stud.py -- --category hub --only hub_ground --compact-hub --out assets/voxel-stud/compact-hub
blender -b --python-exit-code 1 --python assets/_kit/voxel_review.py -- --out assets/voxel-stud --compact-hub
blender -b --python-exit-code 1 --python assets/_kit/combine.py -- --dir assets/voxel-stud/compact-hub --prefix hub_ground --out "assets/voxel-stud/compact-hub/Compact Hub Floor.glb"
```

`--preview` adds renders. The builds generate their own Blender geometry and packed textures locally. Reference images informed the shapes, spacing, and materials.
