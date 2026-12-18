# Hex-Vectors

**Version 1.0.1 | Stable Release | Standalone FiveM Utility**

Developed by github.com/JustJason-Dev.

Hex-Vectors is an admin/developer tool for collecting precise coordinates and previewing orb, ped and prop placement directly in FiveM. Its compact rainbow tie-dye interface provides live coordinates, adjustable placement and copy-ready Lua vectors.

## Release status

Version 1.0.0 is the first official public release, incorporating the complete advanced placement build. The developer reports that the resource appears to work from start to finish in FiveM. Independent runtime and performance verification has not been performed.

## Features

- Up to 70 meters of targeting range for orb, ped and custom prop previews.
- Standalone: no framework, database or external dependencies.
- Live Vector2, Vector3, Vector4, standalone heading and separate rotation outputs, labeled and rounded to three decimal places.
- Adjustable orb preview (0.01–0.30), male and female ped previews, and custom object model previews.
- Eight marker colors and a visible directional arrow.
- Freemode (default), Ground Snap and Surface Snap.
- Custom ped models, including streamed models and animals.
- Integrated recent-model dropdowns (10 props and 10 peds), plus 30 copied values in history.
- Manual coordinates and rotation, frozen X/Y adjustments, undo/redo, opacity, optional world-axis gizmo and frozen preview collision.
- Lua, JSON and plain numerical copy formats; persistent local preferences and history via resource KVP.
- Right-aligned, vertically centered rainbow UI with stationary header, border and controls, themed dropdowns and inset scrollbar.
- Full three-axis rotation for all previews: heading, pitch and roll.
- Combined Adjustment Speed slider and hold-to-repeat arrow controls.
- Frozen placement with WASD movement, right-click camera control and an aiming dot.
- Reset Adjustments and Reset Tilt controls.
- Copy-ready full prop configuration including model, coordinates and rotation.
- Local, non-networked preview entities with automatic cleanup.

## Installation

1. Place the `hex-vectors` folder in your server's resources directory.
2. Add the following to `server.cfg`:

```cfg
add_ace group.admin command.vectors allow
ensure hex-vectors
```

3. Start or restart the resource. Players must belong to an authorized ACE group to use `/vectors`.

## Commands and controls

| Control | Action |
| --- | --- |
| `/vectors` | Open or close the tool |
| Mouse aim | Select a surface within 70 m |
| E | Freeze or unfreeze the preview |
| Z | Cycle marker colors |
| Up / Down | Raise / lower in Freemode |
| Left / Right | Adjust heading |
| Shift + Up / Down | Adjust preview pitch |
| Shift + Left / Right | Adjust preview roll |
| Ctrl + Left / Right | Adjust world X while frozen |
| Ctrl + Up / Down | Adjust world Y while frozen |
| WASD | Move while frozen |
| Hold right mouse | Look around while frozen; release to restore cursor |
| Backspace | Close the tool |

Freeze a valid preview to access settings and copy buttons. Arrow keys repeat after a 250 ms initial delay, then every 50 ms. Adjustment Speed controls both angular increments (0.1–5 degrees, default 0.5) and height increments (0.001–0.050 m, default 0.005 m).

## Placement and previews

Freemode permits manual height adjustments. Ground Snap probes downward for a suitable surface; it does not automatically compensate for every prop's model origin. Ped previews use native entity positioning to align feet with the selected surface. Custom props use their model origin. For unusual models, adjust height in Freemode.

To preview a prop, freeze the tool, select Custom prop, enter its model name (for example `prop_strip_pole_01`) and click Load. Streamed custom models must be available to the client. Unfreeze to aim, then freeze to inspect and copy. Reset Adjustments clears height offset, heading, pitch and roll without changing the selected preview or other settings. Reset Tilt clears only pitch and roll. Heading initially follows the player's facing direction.

## Advanced placement

Expand Advanced Placement to access manual coordinates, opacity, distance, positioning axes, collision and undo/redo. Manual entry switches to Freemode. Surface Snap aligns the local up axis with the hit surface normal while aiming. Undo/redo covers frozen arrow gestures and manual/reset edits, not model or settings changes. Collision is optional and disabled when unfreezing. The gizmo displays world axes, not draggable handles. Select Custom ped or Custom prop to enter a model or choose a recent one directly from its model field.

## Copying coordinates

Heading and Rotation share a compact row, with independent labels and Copy buttons.

| Output | Values |
| --- | --- |
| Vector2 | X, Y |
| Vector3 | X, Y, Z |
| Vector4 | X, Y, Z, heading |
| Heading | Standalone heading in degrees |
| Rotation | Pitch, roll, yaw (heading) |
| Full prop configuration | Model, Vector4 coordinates and rotation |

Copy format applies to vector and rotation fields; full prop configuration remains Lua.

Vector4 alone cannot preserve pitch or roll. Use the separate Rotation field or full prop configuration for tilted props. If clipboard copying is unavailable, select the field and press Ctrl+C.

### Reproducing prop placement

```lua
local model = joaat('prop_strip_pole_01')
local coords = vector4(457.550, -851.820, 27.450, 279.360)
local rotation = vector3(45.000, 90.000, 279.360)

RequestModel(model)
while not HasModelLoaded(model) do Wait(0) end
local prop = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, false)
SetEntityRotation(prop, rotation.x, rotation.y, rotation.z, 2, true)
FreezeEntityPosition(prop, true)
SetModelAsNoLongerNeeded(model)
```

Use the same model, object origin and rotation order (2) as the preview. Other scripts may apply their own offsets or physics. Copied values are rounded to three decimals.

## Performance

No idle Lua polling thread runs when the tool is closed. Active aiming raycasts are throttled to approximately 30 Hz; frozen placement stops continuous aiming raycasts. Ground snapping can perform additional probes as needed. UI messages are deduplicated and preview drawing runs only while the tool is open. No database or preview synchronization is required. Actual resmon readings depend on the client and active preview; no numerical benchmark is claimed.

## Changelog

### 1.0.0 — Stable release

- Initial public release, including all placement, preview, rotation, clipboard and UI features above.
- Final 70-meter targeting range.
- Release documentation and resource manifest finalized.

Custom prop and ped model fields include an integrated dropdown of the 10 most recently loaded models. Select a recent model to load it immediately.

## Preview light effects (1.0.1)
Custom prop previews have a light effects checkbox, enabled by default. It uses SetEntityLights on the local preview only. Baked emissive textures and some model-specific effects may remain visible. No additional polling.
