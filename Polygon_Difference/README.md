# Polygon Difference

## Overview

Creates the geometric difference:

```text
Result = Polygon A - Polygon B
```

Polygon A is the single base boundary. Polygon B is selected with a `Source_Box` and may contain one or more cutting boundaries. The macro writes each supported result boundary as a closed Super string in the selected output model.

## Features

- Selects one or more cutting polygons in a `Source_Box`; a single cutter still works normally.
- Accepts closed Super strings containing lines or arcs, and native 12d Circle elements, in supported Polygon A/cutter combinations.
- Treats overlapping or intersecting cutters collectively as the subtraction region.
- Uses dynamically sized storage for vertices, intersections, nodes, edges, half-edges and faces.
- Supports crossing boundaries and partial overlaps.
- Writes multiple disconnected result polygons as separate Super strings.
- Registers all generated polygons as one grouped Undo operation (`Ctrl+Z`).
- Calculates each output element's extent, recalculates the output model extent and redraws the model.
- Leaves Polygon A and all selected cutters unchanged.

## Requirements

- 12d Model V15. Compatibility with later versions has not been verified.
- When distributing source, compile with cc4d/12dPL and make the existing `standard_library.h` and `size_of.h` includes available through the compiler's include configuration.
- Selected inputs must be valid, closed, simple boundaries or native Circles.

## Installation

Install the compiled `Polygon_Difference.4do` in a macro location recognised by your 12d Model setup. Installation folders vary between organisations and workstations; use the location configured for your environment.

If you are distributing or installing the source instead, compile `Polygon_Difference.4dm` with the cc4d compiler for 12d Model V15. The central include files `standard_library.h` and `size_of.h` must be resolvable by the compiler. The development copy in this workspace is under `Code/Polygon_Difference`; this is an example source location, not a required installation folder.

## Usage

1. Start **Polygon Difference** from the 12d Model macro environment.
2. Select the base boundary for **Polygon A**. Use a closed line/arc Super string or a native Circle.
3. Use the **Polygon B** `Source_Box` to select one or more cutting boundaries. A single cutter works as before.
4. Select an existing output model or create one in the **Output model** box.
5. Click **Process**.
6. Review the status message and inspect the output model.
7. Use **Ctrl+Z** once to undo the complete generated result.

## Supported geometry

- Closed Super strings containing lines.
- Closed Super strings containing arcs.
- Native 12d Circle elements.
- Supported combinations of these types for Polygon A and the cutters.

## Multiple cutters

For multiple Polygon B selections, the result is:

```text
Result = A - (B1 ∪ B2 ∪ B3 ...)
```

The selected cutters are processed collectively as the subtraction region, including when they overlap or intersect. Polygon A cannot also be selected as a cutter, and duplicate cutter elements are rejected.

## Supported scenarios

- Partial overlaps and crossing boundaries.
- One or multiple cutters, including overlapping/intersecting cutters.
- Polygon minus Circle.
- Circle minus polygon.
- Circle minus Circle.
- Multiple disconnected result polygons.
- Line and arc boundaries in closed Super strings.

## Behaviour with no output

- **The selected cutters create an enclosed internal removal region in Polygon A:** the result would require a hole, which this release does not output; the macro warns and creates no output.
- **The selected cutters collectively cover Polygon A:** the difference is empty.
- **Identical geometry:** the difference is empty.
- **Disjoint boundaries:** no output is created.
- **Point-only contact:** there is no subtractable area, so no output is created.
- **Shared boundary without area overlap:** no output is created.
- **Invalid, open or self-intersecting input:** the operation is rejected.

## Known limitations

- Output polygons with holes are unsupported.
- Arcs and Circles are linearised for topology processing.
- Topology processing uses XY coordinates; output vertex Z values are 0.0.
- Very large boundaries may take longer to process because segment intersection and self-intersection checks compare segment pairs and are quadratic or approximately O(n²).
- Inputs must be valid simple boundaries.

## Geometry tolerance

- Node tolerance: **0.001 model units**.
- Curve linearisation tolerance: **0.001 model units**.
- Maximum angular step: **5 degrees**.

The meaning of a model-unit tolerance depends on the units used by the project. Curved input is represented by straight segments within the linearisation tolerance, subject to the maximum angular step.

## Testing

The release owner reports that the multi-cutter version was manually tested successfully in 12d Model V15. The following is a regression test matrix; it does not claim that every listed case was run.

| # | Test case | Expected result |
|---:|---|---|
| 1 | Partially overlapping rectangles | Closed Super string for A minus the selected cutter or cutters. |
| 2 | Polygon and partially overlapping Circle | Correct difference boundary with the Circle linearised. |
| 3 | Circle minus polygon | Correct remaining Circle boundary as a closed Super string. |
| 4 | Two overlapping Circles | Correct A minus B boundary with both Circles linearised. |
| 5 | One or more cutters inside Polygon A, enclosing a removal region | Unsupported-hole warning; no output. |
| 6 | Multiple cutters collectively cover Polygon A | Empty-result warning; no output. |
| 7 | Disjoint inputs | No output. |
| 8 | Tangent or point contact | No subtractable area; no output. |
| 9 | Shared boundary with no area overlap | No output. |
| 10 | Multiple overlapping/intersecting cutters | Their combined subtraction region is processed in one operation. |
| 11 | Inputs that produce multiple disconnected results | One closed output Super string per result polygon. |
| 12 | Closed Super string containing arcs | Correct difference using linearised arc segments. |
| 13 | Select Polygon A as a cutter or select a cutter more than once | Selection validation warning; no output. |
| 14 | Invalid, self-intersecting or open input | Operation rejected with a status message. |
| 15 | Undo after creating multiple outputs | One Ctrl+Z reverses the complete output operation. |
| 16 | Inspect immediately after processing | Output model extent is recalculated and the model is redrawn. |

## Licence

This macro may be reproduced, modified and used without restriction. The author grants all users Unlimited Use of the source code and any associated files, for no fee. Unlimited Use includes compiling, running, and modifying the code for individual or integrated purposes. The author also grants 12d Solutions Pty Ltd and other users permission to incorporate this macro, in whole or in part, into other macros or programs.

Attribution in the source: **KLP / Microsoft Copilot**. No standard licence identifier is asserted.

## Version history

### 2.0.0 — 1 December 2026

- Replaced the single Polygon B selector with a multi-selection `Source_Box`.
- Added support for subtracting multiple cutters collectively in one operation.
- Added duplicate-cutter and Polygon-A-as-cutter validation.
- Retained line, arc and native Circle support, dynamic topology storage, grouped Undo and output extent finalisation.

### 1.0.0 — 30 November 2026

- Initial publication release.
- Supports line, arc and native Circle inputs.
- Uses dynamic topology storage.
- Includes grouped undo and output extent finalisation.
