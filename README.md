# render3d

[ferrebar/render3d](https://pkg.ferron-lang.dev/@ferrebar/render3d) · `anvil add ferrebar/render3d`

Opaque, instanced 3D rendering for Ferron on Vulkan. Your code supplies
a mesh, a list of model transforms and materials, two cameras and a
destination. Two indexed draws render the shadow map and the final image.

![Gull Point, the example scene rendered on Vulkan](examples/island/gull-point.png)

## Try Gull Point

The [example](examples/island/src/main.fer) builds a small island from
2,847 instances of one cube. The [scene](examples/island/src/harbor.fer)
includes a light tower, cottage, a sailboat, firs, birds and tiled water.

Use Ferron 0.11.0-alpha.5 or newer, system GLFW and a Vulkan driver.
The renderer itself only depends on the Vulkan binding. The SPIR-V files
are included.

```sh
cd examples/island
anvil build --release
target/island
target/island --capture island.png
target/island --frames 60
```

Right-drag to look, use WASD to fly, Q/E to descend or climb and the
wheel to move closer or farther. R resets the camera. Click a block to
highlight it. Arrow keys move it in the XZ plane and Page Up/Down change
its height. Escape closes the window. Edits last for the current session.

Capture writes a 1440 × 900 PNG without opening a window. Interactive
play requests vsync. Finite runs prefer mailbox or immediate presentation
because FIFO may stall when a compositor hides a window.

## Use the renderer

- [Camera and picking](src/scene.fer) use right-handed world coordinates,
  +Y up and Vulkan clip depth. Perspective FOV is vertical, in radians.
  For picking, pass normalized top-left screen coordinates to `camera.ray`
  and call `ray.pick(instances)`. This tests transformed unit cubes over
  the near-to-far segment, with a linear search on click. Custom meshes
  need their own hit tests or unit-cube proxies.
- [Mesh.new](src/gpu.fer) takes interleaved position and nonzero normal
  triples as `f32`, plus `u32` triangle indices. `Mesh.cube` builds a
  centered unit cube. An `Instance` carries a nonsingular affine `Mat4`
  and material. RGB values are linear. Use an sRGB destination.
- Create a `Renderer` with the color format, final image layout and desired
  shadow resolution. Create one `Surface` per destination view with
  `renderer.pass`, and one `Stream` per frame slot with enough capacity
  for all instances. Pass a perspective or orthographic camera and an
  orthographic sun camera to `renderer.record` inside an open command
  buffer, outside any pass. The sun view defines the lit direction and
  volume receiving shadows.
- A call clears the destination and draws one mesh batch. The shared
  shadow map assumes ordered use on one graphics queue. Wait for slot
  completion before rewriting stream memory. Keep the renderer and
  destination views alive through surface destruction and drain work
  before releasing resources.
- This initial pipeline uses 128 push-constant bytes, D32 depth, an R32
  float shadow texture, manual filtered shadow comparisons and one
  directional light with hemisphere fill. It has no transparency or
  postprocessing. Model transforms are converted to single precision
  on upload. Normals use the inverse transpose.

## Tests and shader changes

```sh
anvil fmt --check
anvil check
anvil test pkg.tests
for f in shaders/*.vert.slang; do slangc "$f" -target spirv -emit-spirv-directly -matrix-layout-column-major -O3 -entry main -stage vertex -o "${f%.slang}.spv" && spirv-val --target-env vulkan1.3 "${f%.slang}.spv"; done
for f in shaders/*.frag.slang; do slangc "$f" -target spirv -emit-spirv-directly -matrix-layout-column-major -O3 -entry main -stage fragment -o "${f%.slang}.spv" && spirv-val --target-env vulkan1.3 "${f%.slang}.spv"; done
cd examples/island
anvil test pkg.tests
```

The library tests cover camera construction, projection round trips,
clipping, tangent hits, transformed cubes and picking ties. The island
tests need a Vulkan device without a display. They cover custom vertices,
invalid sizes and indices, recovery from instance overflow, and pixels
after depth testing, emission and an empty frame. To test shadows,
a wall and a floating cube are rendered with two opposite light angles,
then the cube is removed. The same six wall locations are compared across
all three readbacks, away from rasterization edges.

## Instance benchmark

From `examples/island`, run `target/island --bench 1000` and
`target/island --bench 10000` after a release build. A wave field replaces
the island and updates every transform on every frame. The benchmark
discards 30 warmup frames and reports 180 samples using nearest-rank
percentiles. It measures CPU wall time including queue waits, excluding
target creation and teardown. These timings cannot establish GPU time
or the number of frames the compositor displayed.

One Linux x86-64 run on a Ryzen 9 7900X3D and GeForce RTX 4090, Ferron
0.11.0-alpha.5, 2048² shadow map. The compositor resized the window
from 936 × 530 to 1854 × 1042 during startup. Values are p50 / p95 / p99
in microseconds, rounded down independently for each stage.

| Stage | 1,000 | 10,000 |
|---|---:|---:|
| Frame | 131 / 145 / 156 | 796 / 1368 / 1387 |
| Input and simulation | 24 / 27 / 32 | 181 / 332 / 349 |
| Wait and acquire | 7 / 10 / 12 | 11 / 20 / 28 |
| Instance upload and recording | 66 / 74 / 78 | 559 / 918 / 938 |
| Submit and present | 32 / 37 / 42 | 43 / 103 / 147 |

## A shared color pass for game UI

For a HUD, call `renderer.open_color_pass` with the same arguments as
`renderer.record`. It finishes the shadow pass, opens the color pass and
draws the mesh batch. After success, record the overlay into the same command
buffer, then call `cmd.end_render_pass()` exactly once, including on overlay
failure. The usual `renderer.record` closes the pass itself. Prepare any UI
uploads and offscreen layers before opening the pass. You can use this path with the `ui_vk` painter and your own slot fences.
