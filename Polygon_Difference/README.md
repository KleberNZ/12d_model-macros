# Polygon Difference

## Overview

Creates the geometric difference:

```text
Result = Polygon A - Polygon B
```

Polygon A is the base boundary. Polygon B is the area removed from it. The macro writes each supported result boundary as a closed Super string in the selected output model.

## Features

- Accepts closed Super strings made from lines and arcs, and native 12d Circle elements, in any supported A/B combination.
- Uses dynamically sized storage for vertices, intersections, nodes, edges, half-edges and faces.
- Supports crossing boundaries and partial overlap.
- Writes multiple disconnected result polygons as separate Super strings.
- Registers all created output polygons as one grouped undo operation.
- Calculates each output element's extent, recalculates the output model extent and redraws the output model.
- Leaves Polygon A and Polygon B unchanged.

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
3. Select the area to remove for **Polygon B** using the same supported input types.
4. Select an existing output model or create one in the **Output model** box.
5. Click **Process**.
6. Review the status message in the panel.
7. Inspect the output model; refresh or redraw the view if your session requires it.
8. Use **Ctrl+Z** to undo all output polygons from that processing operation together.

## Supported scenarios

- Partial overlap between two polygon boundaries.
- Crossing boundaries.
- Polygon minus Circle.
- Circle minus polygon.
- Circle minus Circle.
- Multiple disconnected result polygons.
- Arcs included in a closed Super string.

## Behaviour with no output

- **Polygon B entirely inside Polygon A:** the result would contain a hole, which this release does not output; the macro displays an unsupported-hole warning.
- **Polygon A entirely inside Polygon B:** the difference is empty.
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

Use this manual test matrix inside 12d Model. These are test cases, not claimed runtime results.

| # | Test case | Expected result |
|---:|---|---|
| 1 | Partially overlapping rectangles | Closed Super string for A minus B. |
| 2 | Polygon and partially overlapping Circle | Correct A minus B boundary with the Circle linearised. |
| 3 | Circle minus polygon | Correct remaining Circle boundary as a closed Super string. |
| 4 | Two overlapping Circles | Correct A minus B boundary with both Circles linearised. |
| 5 | Polygon B entirely inside Polygon A | Unsupported-hole warning; no output. |
| 6 | Polygon A entirely inside Polygon B | Empty-result warning; no output. |
| 7 | Disjoint inputs | No output. |
| 8 | Tangent or point contact | No subtractable area; no output. |
| 9 | Shared boundary with no area overlap | No output. |
| 10 | Inputs that produce multiple disconnected results | One closed output Super string per result polygon. |
| 11 | Closed Super string containing arcs | Correct difference using linearised arc segments. |
| 12 | Select the same element for A and B | Same-element warning; no output. |
| 13 | Invalid, self-intersecting or open input | Operation rejected with a status message. |
| 14 | Undo after creating multiple outputs | One Ctrl+Z reverses the complete output operation. |
| 15 | Inspect immediately after processing | Output model extent is recalculated and the model is redrawn. |

## Licence

This macro may be reproduced, modified and used without restriction. The author grants all users Unlimited Use of the source code and any associated files, for no fee. Unlimited Use includes compiling, running, and modifying the code for individual or integrated purposes. The author also grants 12d Solutions Pty Ltd and other users permission to incorporate this macro, in whole or in part, into other macros or programs.

Attribution in the source: **KLP / Microsoft Copilot**. No standard licence identifier is asserted.

## Version history

### 1.0.0 — 30 November 2026

- Initial publication release.
- Supports line, arc and native Circle inputs.
- Uses dynamic topology storage.
- Includes grouped undo and output extent finalisation.
