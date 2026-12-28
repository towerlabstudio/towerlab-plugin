# TowerLab

Studio plugin for building towers. It docks on the left and opens from a toolbar button. The widget is a Fusion app: a header, then one page at a time.

Home is a grid of module cards. Each card opens a tool page. Under the grid, an outlined card opens feedback. Going back is a click anywhere on the header except the search and settings icons. Search is a placeholder and does nothing yet.

| Page id    | Card                 | What it does                                                      |
| ---------- | -------------------- | ----------------------------------------------------------------- |
| `home`     | —                    | Module grid and feedback card                                     |
| `lcp`      | Lighting Preview     | Apply a lighting-changer module, revert it, or export one         |
| `bs`       | Box Selector         | Select parts that sit inside a box built from the selection       |
| `gt`       | Geometry Tools       | Cut, negate, frame, hollow, distribute, and move a model's origin |
| `feedback` | Have ideas or bugs?  | Send a bug report or feature idea                                 |
| `settings` | —                    | Opened from the header. Theme, and update notifications            |
| `update`   | —                    | How to install a newer TowerLab from Manage Plugins                |

`PropertiesPage` exists and is not mounted.

## Repository

Luau is `--!strict`. UI is [Fusion 0.3](https://elttob.uk/Fusion/0.3/), vendored at `src/Fusion`. Rojo 7.7.1 is installed with Rokit (`rokit.toml`).

| Path                       | Role                                                            |
| -------------------------- | --------------------------------------------------------------- |
| `plugin.project.json`      | Plugin build. The tree is `src`                                 |
| `default.project.json`     | Live sync. `src` is parented under `ServerStorage.TowerLab`     |
| `scripts/watch.sh`         | `rojo build plugin.project.json --plugin TowerLab.rbxm --watch` |
| `scripts/build.sh`         | Writes `TowerLab.rbxm` at the repo root                         |
| `scripts/serve.sh`         | `rojo serve default.project.json`                               |
| `src/init.plugin.luau`     | Creates the dock widget and toolbar button, then `App.mount`    |
| `src/App/init.luau`        | Root scope, page state, starts every module                     |
| `src/App/Pages`            | One file per page. Returns the page contents                    |
| `src/App/Modules`          | Tool behavior. No widgets                                       |
| `src/App/Components`       | Shared controls                                                 |
| `src/App/Utils`            | `Layout` and `Style`                                            |
| `src/App/Layout`           | The header                                                      |
| `src/App/Themes.luau`      | Light and dark theme objects, registered with `addTheme`        |
| `src/App/Utils/Theme.luau` | Live theme. `addTheme`, mode, and the values the UI reads       |
| `src/App/Icons.luau`       | `rbxassetid` names                                              |
| `src/App/PageRouter.luau`  | Mounts the active page and slides the rest out                  |
| `.dev`                     | The standalone plugins these tools were ported from             |

`src/init.plugin.luau` has `DEBUG`. While it is true, the toolbar gets an Export button that clones the widget into `ServerStorage.TowerLabGui` and selects it.

## App shape

`App.mount` creates one Fusion scope and two values: `currentPage` (starts at `"Home"`) and `navigatingBackward`. `navigate(page, backward)` sets both. Home passes `navigate` into `HomePage`. The header calls `navigate("Home", true)`.

`PageRouter` gives each page an inner scope the first time it is shown. The page stays mounted through its exit spring, then the scope is destroyed. Forward slides the old page off the left and the new one in from the right. Backward does the opposite. The spring is 6 Hz and critically damped (`speed = 6 * math.pi * 2`, damping `1`). The header title uses that same spring: `TowerLab` on Home, `Home` on every other page.

A page file is `function(scope) -> Instance`. Return a transparent frame with `AutomaticSize = Y`. Put `Layout.List` and `Layout.Pad` on it, and give every child a `LayoutOrder`. The router already wraps that frame in a scrolling frame.

Tool state lives in the module, not the page. The page keeps `scope:Value` flags, refreshes them from `canX()` on `Selection.SelectionChanged` and after each action, and passes `Disabled = scope:Computed(...)` into buttons. A module exposes `start(plugin)` if it needs `plugin:GetSetting`, plus `canX` / `x` pairs. `App.mount` calls every `start`.

## Theme

`Theme` is the only source of color, type, and spacing. Do not write raw `Color3` or pixel paddings in a page when a token exists.

`Colors` is semantic: `Background` (app), `Surface` (cards, buttons, inputs), `Text`, `Muted`, `Disabled`, `Border`, `Accent`, `AccentText`, `AccentBorder`.

`Theme.shade(color, amount)` lightens when `amount` is positive and darkens when it is negative. Amounts live in `ColorModifiers`:

- `Accent` — solid primary buttons
- `Surface` — solid surface buttons, select rows, module cards
- `Subtle` — outline and ghost surface buttons

Each has `Hover`, `Pressed`, and where it applies `Selected`. Outline and ghost primary buttons do not shade. They change `BackgroundTransparency` with `Transparencies.Accent`.

`Typography.Font` is Builder Sans. `FontBold` is the bold face. `SizeSM` is 10, `SizeMD` is 12, `SizeLG` is 16.

`Spacing` is a 4px scale: `XS` 4, `SM` 8, `MD` 12, `LG` 16, `XL` 20, `XXL` 24, `XXXL` 32. Two leftovers are not on that scale: `Field` is 3 (inside a control) and `Compact` is 5 (the header).

`Dimensions.CornerRadius` is 5, `Stroke` is 1. `SizeSM` / `SizeMD` / `SizeLG` are 10 / 16 / 28 and are icon or control sizes, not text sizes.

Hover and press colors are a Fusion spring, usually speed 40 and damping 1, so the change eases instead of popping. Page and title motion stay on the 6 Hz spring.

## Layout and Style

Both take the page scope and return an instance you drop into `[Children]`.

`Layout.List(scope, { Dir, Gap, HAlign, VAlign })` is a `UIListLayout`. `Dir` is `"Row"` or `"Col"` (default `"Col"`). Align keys are `"Left"`, `"Center"`, `"Right"` and `"Top"`, `"Center"`, `"Bottom"`. Sort order is always `LayoutOrder`. An unknown key asserts.

`Layout.Pad(scope, { All, X, Y, Top, Bottom, Left, Right })` is `UIPadding`. A side wins over an axis, and an axis wins over `All`.

`Layout.Grid(scope, { Dir, Count, Gap, Cross })` is a `UIGridLayout`. `Dir = "Row"` fills across `Count` columns and `Cross` is the row height. `Dir = "Col"` fills down `Count` rows and `Cross` is the column width. The gap is removed from the split so cells plus gaps equal the parent.

`Layout.Flex(scope, { Mode, Ratio })` is a `UIFlexItem` on that child. `Mode` is `"None"`, `"Grow"`, `"Shrink"`, `"Fill"`, or `"Custom"`. `"Fill"` takes the leftover space in a row. `Ratio` is the grow ratio for `"Custom"`.

`Style.Corner(scope, { Radius })` defaults to `Theme.Dimensions.CornerRadius`. `Style.Stroke(scope, { Color, Thickness })` requires `Color` and defaults thickness to 1, applied as a border. `Style.Aspect(scope, { Ratio })` is height-dominant, ratio 1 if omitted. `Style.Scale(scope, { S })`, `Style.Limit(scope, { Min, Max })`, `Style.TextLimit(scope, { Min, Max })`, and `Style.Gradient(scope, { From, To, Rot })` wrap the matching constraints.

`Icons` is a dictionary of image ids. Pass `Icons.Search` into `Button` or `Icon`. Add a name there instead of inlining an id.

## Components

Each component is `function(scope, props) -> Instance`. Build it inside the page scope so cleanup stays with the page.

`Button` — `Text`, `Icon`, `Variant` (`"Solid"`, `"Outline"`, `"Ghost"`), `Color` (`"Primary"`, `"Surface"`), `Size` (`"SM"`, `"MD"`, `"LG"`), `Fill`, `Dir` (`"Row"`, `"Col"`), `Disabled`, `Selected`, `OnClick`, `LayoutOrder`. Defaults are solid, primary, MD, row. Icon-only is square. `Fill` stretches it. `Disabled` and `Selected` can be state objects.

`PropertyRow` — `Label`, `Control`, `LayoutOrder`. Label takes 40% of the row, the control takes the rest. The control should be `Size = UDim2.fromScale(1, 1)`.

`NumberInput` — `Value`, `Placeholder`, `Min`, `Max`, `OnChange`. Commits on focus loss. A value outside the range or not a number snaps back.

`TextInput` — `Value`, `Placeholder`, `MultiLine`, `OnChange`, `OnInput`. `OnChange` commits on focus loss. `OnInput` fires as the text changes. `MultiLine` wraps and starts from the top.

`Select` — `Value`, `Options`, `Placeholder`, `Disabled`, `OnChange`. `Options` is an `Enum`, or a list of strings, numbers, booleans, `EnumItem`s, or `{ Value, Label }`. The menu is a popup on the dock widget.

`Checkbox` — `Value`, `OnChange`, `Disabled`.

`ModuleCard` — `LayoutOrder`, `Label`, `Icon`, `Variant` (`"Solid"`, `"Outline"`), `OnActivated`, `Selected`, `Disabled`. Home uses this. Outline is the feedback card.

`Icon` — `Image`, `Size` (pixels, default `Dimensions.SizeMD`), `Color`, `Transparency`, `Rotation`, `LayoutOrder`. `Active` is false so it does not take clicks.

`Spacer` — `LayoutOrder`. A row flex filler.

A tool section on a page reads top to bottom: a bold heading (`SizeMD`, `FontBold`), the action button, `PropertyRow`s for that action's settings, then a wrapped hint in `Colors.Muted`. Two actions in one row go in a frame of height 32 with `Layout.List` row, each button in a slot that uses `Layout.Flex` `Fill`.

## Place data and undo

Anything the plugin stores in the place goes in `ServerStorage._TowerLab`, created by `PlaceStore.start`.

| Folder     | Lifetime                                                                                                              |
| ---------- | --------------------------------------------------------------------------------------------------------------------- |
| `Settings` | Saved with the place                                                                                                  |
| `Backups`  | Saved with the place. Lighting's revert snapshot is the `LightingBaseline` StringValue here                           |
| `Volatile` | Cleared when Studio starts. A session id on `StudioService` (not saved in the place) decides that this process is new |

`PlaceStore.park(instance)` reparents into `Volatile`. Do not `Destroy` something the user should be able to undo. A parent change stays on the history stack. A destroy often does not.

Edit the place inside one recording:

```lua
local recordingId = ChangeHistoryService:TryBeginRecording("ActionName", "Action Name")
-- if recordingId is nil or "", change nothing
local ok, result = pcall(action)
ChangeHistoryService:FinishRecording(recordingId, if ok and result ~= nil and result ~= false
    then Enum.FinishRecordingOperation.Commit
    else Enum.FinishRecordingOperation.Cancel)
```

`Selection:Set` belongs inside that recording so undo restores the previous selection too. Clone a part, parent it, then set `Size` and `CFrame`. History only records property changes after the instance is in the place. If a recording is already open, `PlaceStore` joins it instead of starting a second one.

Plugin preferences that are not part of the place go through `PluginConfig`. It stores one JSON document under the plugin setting `TowerLab`, with `version` for later migrations. Theme, box-select mode, lighting apply mode, update notifications, the cached latest release, and a permanent `installationId` live there. The installation id is a UUID created once per plugin install and sent with feedback instead of a Roblox user id.

Feedback posts to `POST /api/v1/feedback` with the message, category (`bug` or `feature`), installation id, and plugin version. The page only treats the send as successful when the backend confirms the JSONL write.

The header shows `v` plus the installed version from `src/version.luau`. `Updates` reads that cache immediately, then refreshes it from `GET /api/version`. A newer release turns the header text into a badge. A hotfix uses the accent color. Notifications can be all releases, hotfixes only, or off.

`App/Themes.luau` registers each full theme with `Theme.addTheme`. Auto, Light, and Dark swap that whole object. The fields on `Utils/Theme` are Fusion values. Bind them on instances. Inside a `Computed`, read them with `use`.

## Tools

**Lighting Preview.** Reads a selected lighting-changer module, applies it over the current lighting, and keeps the previous lighting in `Backups`. Undo restores that snapshot. Export writes a module. An old `LCP_Baseline` attribute on `Lighting` is copied into the backup once.

**Box Selector.** Builds a box from the selection (`BoxMode`) and selects parts that pass the inside test (`InsideMode`). Majority is the default test. Settings are plugin settings.

**Geometry Tools.** One undo step per action. Removed parts are parked, and the new parts are selected.

- Cut takes every selected solid part and the selected negates. Each part is cut in its own space. A negate is parked only if it hits a part.
- Negate wraps `plugin:Negate` in a recording, because that call does not record on its own.
- Frame puts walls just outside every selected solid part, in one undo step. Thickness is the shared wall thickness. Direction `Y`, `X`, or `Z` leaves that axis open. `Box` covers all six faces. Walls stay the size of the face they cover, so corners stay open. A part that cannot take the frame stays selected.
- Hollow turns every selected solid part into a six-wall room, inside or outside, at the same thickness, in one undo step. A part that is too small for an inside hollow stays selected.
- Distribute spaces the parts between the two farthest selected parts.
- Recenter Origin moves the model pivot to the parts. Parts to Origin moves the parts to the pivot.
