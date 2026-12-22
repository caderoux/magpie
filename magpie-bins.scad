// Two Gridfinity bins for the Magpie pen, with Gridfinity Refined feet: UPRIGHT in a 1 x 1 (desk or deep drawer) and
// LYING in a 1 x 4 (shallow drawer).
//
// Render:  openscad -D 'bin="lying"' -o magpie-bin-lying.3mf magpie-bins.scad
// bin: upright, lying, and the checks fit_upright and fit_lying (the pen in its bin; must render EMPTY;
//      -D shift=1.5 must make them render something).
//
// TO RENDER THESE you need pen-holder-1x2.stl beside this file, from
// https://github.com/caderoux/StickyNoteStencils/blob/main/bins/pen-holder-1x2.stl (CC BY-SA 4.0). One of its feet is
// used here. It carries the foot of Kytor's "Gridfinity Refined Base STP/STEP Files" (CC BY-SA 4.0,
// https://www.printables.com/model/971527), a remake of grizzie17's Gridfinity Refined
// (https://www.printables.com/model/413761). The bins made here are CC BY-SA 4.0 too.
include <magpie.scad>
part = "none";                                   // none of the pen file's own layouts

bin = "upright";
shift = 0;                                       // moves the pen off its place, to prove the checks
REFINED = "pen-holder-1x2.stl";

GF = 42;  GAP = 0.5;  U = 7;  CORNER = 3.75;  FOOT_H = 4.75;
LIP_TOP = 3.55;
floor_z = 7;

module rrect(w, l, r) offset(r = r) square([w - 2 * r, l - 2 * r], center = true);
module slab(w, l, r, z, h = 0.01) translate([0, 0, z]) linear_extrude(h) rrect(w, l, r);
module foot() intersection() {                   // the pen holder's cell at y = -21, moved to the origin
    translate([0, GF / 2, 0]) import(REFINED, convexity = 8);
    // rounded: above FOOT_H the source is its body, square where its two cells meet
    linear_extrude(FOOT_H + 0.01) rrect(GF - GAP, GF - GAP, CORNER);
}
// A solid bin n cells long (along y), units tall, with its stacking lip.
module blank(n, units) {
    w = GF - GAP;  l = n * GF - GAP;  top = units * U;
    for (j = [0 : n - 1]) translate([0, (j - (n - 1) / 2) * GF, 0]) foot();
    difference() {
        slab(w, l, CORNER, FOOT_H, top + LIP_TOP - FOOT_H);
        // the lip's inside: in 2.6 at the body's top, 45 degrees to 1.9, straight, 45 degrees out
        for (s = [[0, 2.6, 0.7, 1.9], [0.7, 1.9, 2.5, 1.9], [2.5, 1.9, 4.55, -0.15]]) hull() {
            slab(w - 2 * s[1], l - 2 * s[1], CORNER - s[1], top + s[0]);
            slab(w - 2 * s[3], l - 2 * s[3], CORNER - s[3], top + s[2]);
        }
    }
}

// ---- upright, nose down ------------------------------------------------------------------------------------------
v_units = 6;
socket_af = body_d + 0.8;
park = 36;                                       // a ring left on the pen sits here or higher (below the grooves at 42)
module upright() difference() {
    blank(1, v_units);
    translate([0, 0, floor_z]) linear_extrude(v_units * U) oct(socket_af);
    translate([0, 0, v_units * U - 1.5]) linear_extrude(1.6, scale = (socket_af + 3.2) / socket_af) oct(socket_af);
}

// ---- lying, the barrel's flat down -------------------------------------------------------------------------------
h_units = 3;                                     // 24.55 to the lip's top
axis_z = 13.5;                                   // the barrel then lies on the floor at 7
nose_y = 80.5;                                   // the nose's end; the pen runs towards -y
pen_len = btn_x + btn_t;                         // 125 at rest
spare_y = -64;                                   // the two spare rings, past the button
trough_r = 11.2;                                 // round the 22 mm ring
module lay() translate([shift, nose_y, axis_z]) rotate([90, 0, 0]) children();
module box(x, y0, y1, z0) translate([-x, y0, z0]) cube([2 * x, y1 - y0, 40]);
module lying() difference() {
    blank(4, h_units);
    box(body_d / 2 + 0.7, nose_y - pen_len - 1, nose_y + 0.5, floor_z);                       // barrel and button
    box(flange_w / 2 + 0.6, nose_y - body_l - flange_t - 0.5, nose_y - body_l + 0.5, floor_z);  // the finger rest
    box(17, nose_y - 75, nose_y - 50, 10);                                                    // fingers, to lift it
    // room for a ring within 30 of the nose. It dips below the floor, so it stops short of the joint between two feet
    // (y = 42), where it would break through the bottom.
    translate([0, nose_y + 0.5, axis_z]) rotate([90, 0, 0]) cylinder(r = trough_r, h = nose_y + 0.5 - 46);
    translate([0, spare_y, floor_z]) cylinder(d = 23, h = 40);
    translate([0, spare_y, 12]) hull() for (x = [-10, 10]) translate([x, 0, 0]) cylinder(d = 14, h = 40);
}

// The assembled pen, as much of it as shows: barrel, rear cap, spring, button, and the widest ring at z = at.
module pen(at) {
    body();  cap();  spring(spring_rest);  button(btn_x);
    translate([0, 0, at]) ring(22, 22);
}

if (bin == "upright") upright();
else if (bin == "lying") lying();
else if (bin == "fit_upright") intersection() { upright(); translate([shift, 0, floor_z + 0.01]) pen(park); }
else if (bin == "fit_lying") intersection() { lying(); translate([0, 0, 0.01]) lay() pen(ring_at); }
