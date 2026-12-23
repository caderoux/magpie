# Magpie

A printed pen that picks small steel parts out of awkward places and drops them where you want them. No electronics.

Press the button and a magnet stack slides to the thin, closed nose and picks up. Let go and a spring pulls the magnets
16 mm back. The parts have nothing to follow, so they drop.

Also on [Printables](https://www.printables.com/model/1972357-magpie-magnetic-pick-up-pen-for-small-steel-parts) and
[MakerWorld](https://makerworld.com/en/models/3890960-magpie-magnetic-pick-up-pen-for-small-steel-parts).

## Safety

Neodymium magnets are dangerous if swallowed. Keep the loose magnets and the pen away from children and pets, and
check that the rear cap is pinned.

## What you need

| Item | Size |
|---|---|
| Magnets | 2 neodymium discs, 8 mm across x 6 mm |
| Compression spring | 0.55 mm wire, 6.5 mm outside, 25 mm long (it must squeeze to under 8 mm) |
| Pin | 10.4 mm of 1.75 mm filament |
| Glue | for the stem's two ends (never for the magnets) |

## Files

| File | What it is |
|---|---|
| `prints/magpie-pen.3mf` | the pen's five parts and three deflector rings |
| `prints/magpie-bin-upright.3mf` | Gridfinity 1 x 1, 6 units: the pen stands nose down |
| `prints/magpie-bin-lying.3mf` | Gridfinity 1 x 4, 3 units: the pen lies flat, with room for two spare rings |
| `magpie.scad`, `magpie-bins.scad` | OpenSCAD source |

Print at 0.16 mm layers (as set in the 3MF files), without supports, in the orientation given.

## Assembly

1. Slide the two magnets, stuck together, into the head through its side window.
2. Glue the stem into the back of the head.
3. Slide the head into the barrel from the back.
4. Slide the rear cap over the stem and into the barrel, its flat on the same side as the barrel's printing flat.
5. Push the pin through the holes near the back of the barrel.
6. Put the spring over the stem, and glue the button onto the end of the stem.

To take it apart you have to get the button off the stem, so use a glue you can break, such as a small drop of
cyanoacrylate. To get the magnets back, push them out through the holes in the back of the head.

## Deflector rings

Parts can cling to the side of the barrel and follow the magnets up. A split ring near the nose stops them. Try each
and slide it to where it works best.

| Notches | Ring |
|---|---|
| 1 | flat, 18 mm |
| 2 | flat, 22 mm |
| 3 | cone, 20 mm |

In the upright bin, slide a ring up to just below the grip grooves first. In the lying bin, keep it within 30 mm of the
nose.

## Changing it

The numbers at the top of `magpie.scad` set the magnet size, travel and length. `magpie-bins.scad` builds the bins on
`gridfinity-refined-foot.stl`.

The 3MF files in `prints/` are Bambu Studio projects with their print settings. After changing a `.scad` file, run
`python tools/update_3mf.py` to put the new geometry into them; the settings and plate layout are kept.

## Licences

Source: MIT. Pen and ring models: CC BY 4.0. Bins: CC BY-SA 4.0, with credit to Kytor and grizzie17 for the Gridfinity
Refined foot. See [LICENSE](LICENSE).
