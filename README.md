# SketchUp Pipes

A SketchUp Ruby extension starter for modeling pipe runs and fittings. The
SketchUp 2027 MVP supports straight hollow pipe and one hollow 90-degree elbow
only; it is not a complete routing or fitting library. It includes:

- Straight hollow pipe segments drawn with SketchUp inference and axis-aware
  endpoint snapping.
- A hollow 90-degree elbow with two explicit connector ports.
- User-entered material, designation, outside diameter, wall thickness, and
  standard reference.
- A basic bill of materials with part counts and centerline lengths.

Every part is a SketchUp group with saved connector positions and outward port
axes. A snap requires the same material and outside diameter/wall thickness;
the port axes must oppose each other, and snapped pipe endpoints must be
collinear. The connector records are model attributes, so they persist with the
SKP and can be queried by later routing or fitting tools.

## Standards data

No verified TISI/Mor Ork pipe or fitting size tables are bundled in this phase.
The TISI public standards catalogue is the intended starting point for future
verified datasets, but its current web interface did not expose a usable table
of pipe dimensions during this implementation. All dimensions are therefore
user-entered and the default reference is **User-defined / unverified**. Do not
use this phase as a standards-compliance checker or as a substitute for
manufacturer data. A later data phase should add records only with a traceable
standard number, edition, product/material scope, and source URL.

## Install

Run the packaging script from PowerShell:

```powershell
.\tools\package-sketchup-pipes.ps1
```

It creates `dist\SketchUpPipes.rbz`. In SketchUp 2027, open **Extension
Manager**, choose **Install Extension**, and select that file. Restart SketchUp
if requested, then use **Extensions > SketchUp Pipes**.

To use the pipe tool, enter the material and dimensions, click a start point,
then click an end point. Enter lengths with units (for example `50 mm`) to avoid
depending on the model's current display units. For an elbow, enter the same dimensions and its
centerline bend radius, then click where its first connector should be placed.
The elbow's fixed local orientation turns from +Z to +X. A pipe may begin at
its first port and travel outward, or end at its second port; use the on-screen
inference marker to see compatible snap targets.

## Verification

The packaged RBZ was loaded in a real SketchUp 2027 instance for a runtime smoke
check. That check created straight-pipe and elbow geometry and verified their
connector snap compatibility and opposed port axes. It was not a full manual
interactive-placement test, and the TestUp tests in
`tests\SketchUp Pipes\TC_Pipes_Main.rb` were not run. Run those tests inside
SketchUp when validating a local installation.

## References

- SketchUp Ruby API: [InputPoint](https://ruby.sketchup.com/Sketchup/InputPoint.html),
  [Entities](https://ruby.sketchup.com/Sketchup/Entities.html),
  [AttributeDictionary](https://ruby.sketchup.com/Sketchup/AttributeDictionary.html),
  [Transformation](https://ruby.sketchup.com/Geom/Transformation.html),
  [Model operations](https://ruby.sketchup.com/Sketchup/Model.html#start_operation-instance_method),
  and [Extension requirements / RBZ layout](https://ruby.sketchup.com/file.extension_requirements.html).
- Thai Industrial Standards Institute: [public standards catalogue](https://www.tisi.go.th/website/standardlist/).

## License

The project retains the MIT license and attribution from the original
SketchUp extension VS Code template. See [LICENSE.md](LICENSE.md).
