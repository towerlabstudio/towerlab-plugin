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
./scripts/watch.sh
```

compile the plugin into a build (will be put in the repo's root as `TowerLab.rbxm`)

```sh
./scripts/build.sh
```

live sync with your studio (you need the rojo plugin)

```sh
./scripts/serve.sh
```
