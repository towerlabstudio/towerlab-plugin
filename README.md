# TowerLab

the convenient tower building plugin

# development

setup the repo and install rojo

```sh
git clone https://github.com/towerlabstudio/towerlab-plugin.git
cd TowerLab
rokit install
```

watch mode for developing the plugin (live reload omg!!!)

```sh
./scripts/dev.sh
```

compile the plugin into a build (will be put in the repo's root as `TowerLab.rbxm`)

```sh
./scripts/build.sh
```

live sync with your studio (you need the rojo plugin. i never use this, but you can use this in case you need to test it out in studio or look at it or something idk)

```sh
./scripts/studio.sh
```

regarding `./scripts/generate-version.sh`, dont run this script, this is used internally by the github actions deployment workflow

## debug mode

debug mode adds two more buttons into the toolbar: `EXPORT UI` and `COLORS`. debug mode is enabled once you run `dev.sh` or `studio.sh`, and is not available once you make the production build using `build.sh`.

`EXPORT UI` creates a clone of the plugin's ui and reparents it to `ServerStorage`, so you can inspect the ui directly using explorer and properties.

`COLORS` exports ALL of the current Roblox Studio's available theme colors (using `settings().Studio.Theme:GetColor()`) and prints it out in console as JSON. i used this while making the light theme in v0.2.0 i think.

note: there is a file at `src/debug.luau`. it returns either `true` or `false`. this was made to replace the static `DEBUG` variable in `src/init.plugin.luau`. it gets overwritten based on the scripts that you run. both `dev.sh` and `studio.sh` set it to `true`, meanwhile `build.sh` temporarily sets it to `false` for the rojo build, and reverts back to `true` (this is so git wont start committing the change lmao).
