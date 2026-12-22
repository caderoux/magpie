// Magpie: a hand-held magnetic pick-up pen for small steel parts, with no electronics.
//
// A magnet stack in the end of a plunger moves inside a closed barrel. Press the button: the magnets go to the thin
// nose and pick up. Let go: a spring pulls them 16 mm back, and the parts have nothing to follow, so they drop.
//
// Render one part:  openscad -D 'part="body"' -o body.stl magpie.scad
// part: plate (everything), body, cap, head, stem, button, rings, and the checks rest_hit, eng_hit, pin_hit (each must
//       render EMPTY; -D rest_shift=0.5 or -D cap_shift=1 must make them render something).
//
// Millimetres. Along the axis, 0 is the outer face of the nose. The spring is OUTSIDE the barrel, round the stem,
// between the rear cap and the button. The magnets are not glued: they slide into the head from the side and the barrel
// holds them in, so you can get them back. The outside is eight-sided, so the barrel prints lying on a flat, and the
// bore's roof is 45 degrees to a short bridge. No supports.

part = "plate";

magnet_d = 8;   stack = 12;        // two 8 x 6 mm discs
nose_t = 0.8;                      // the nose wall
floor_t = 0.6;                     // the head's floor under the magnets
travel = 16;                       // how far the magnets back away from the nose
body_l = 90;                       // nose face to the finger rest
grip_from = 42;                    // grooves from here up; below it the deflector rings slide
grip_pitch = 3;  grip_deep = 0.4;
flange_w = 32;  flange_d = 15;     // the finger rest, for holding it like a syringe
cap_flat = 4.4;                    // axis to the flat the rear cap prints on
ring_at = 5;                       // where a ring sits, from the nose (used by the bins' fit check)

spring_od = 6.5;                   // compression spring, 0.55 wire x 6.5 x 25 mm
spring_rest = 24;                  // its length at rest (1 mm preload); pressed it is spring_rest - travel

slot_d = magnet_d + 0.2;           // the magnets' seat and the window they slide in through
head_d = slot_d + 1.6;
head_flat = 0.3;                   // taken off the back of the head, to print on
push_d = 3;                        // holes to push the magnets back out
seat_l = stack + 0.2;
rear_l = 5;                        // solid behind the magnets, holding the stem
stem_socket = 4;
head_l = floor_t + seat_l + rear_l;
bore_d = head_d + 0.6;
body_d = 13;                       // across the flats
stem_d = 4.8;                      // inside the spring
stem_flat = 0.4;
guide_d = stem_d + 0.4;
flange_t = 3;
plug_fit = 0.1;                    // the rear cap is a push fit, locked by a cross-pin
pin_d = 1.75;                      // a piece of 1.75 mm filament, through both walls and a groove across the plug
pin_y = 4;
pin_z = body_l - 5;
pin_len = 2 * (body_d / sqrt(2) - pin_y);             // flush with the outside
btn_t = 8;  dome_r = 4;  socket = 4.5;

x_rest = nose_t + travel;          // the head's front face at rest
x_plug = x_rest + head_l;          // the cap's inner end: the rest stop
plug_l = body_l - x_plug;
btn_x = body_l + flange_t + spring_rest;              // the button's front face at rest
stem_l = btn_x + socket - (x_plug - stem_socket);     // socket to socket

$fn = 64;

echo(str("body d=", body_d, "; total at rest ", btn_x + btn_t, "; stem ", stem_l, "; pin ", pin_len));

// ---- parts, in the pen's frame but along z; the head's window faces +y ---------------------------------------------
module oct(af) rotate(22.5) circle(d = af / cos(22.5), $fn = 8);     // across the flats
module bore2d(d = bore_d) {                          // +y is up on the bed: 45 degree roof, short flat bridge
    r = d / 2;  c = r * cos(45);  top = r + 0.15;  x = r * sqrt(2) - top;
    circle(d = d);
    polygon([[-c, c], [c, c], [x, top], [-x, top]]);
}
module groove() {                                    // one 45 degree V round the eight faces
    narrow = body_d - 2 * grip_deep;
    difference() {
        linear_extrude(2 * grip_deep) square(3 * body_d, center = true);
        linear_extrude(grip_deep, scale = narrow / body_d) oct(body_d);
        translate([0, 0, grip_deep]) linear_extrude(grip_deep, scale = body_d / narrow) oct(narrow);
    }
}
module body() difference() {
    linear_extrude(body_l) oct(body_d);
    for (z = [grip_from : grip_pitch : body_l - 3]) translate([0, 0, z]) groove();
    translate([0, 0, nose_t]) linear_extrude(body_l) bore2d();
    translate([0, pin_y, pin_z]) rotate([0, 90, 0]) linear_extrude(3 * body_d, center = true) bore2d(pin_d + 0.05);
}
module pin() translate([-pin_len / 2, pin_y, pin_z]) rotate([0, 90, 0]) cylinder(d = pin_d, h = pin_len);
module cap() difference() {
    union() {
        // the long plug fits tight only at its two ends
        translate([0, 0, x_plug]) cylinder(d = bore_d - plug_fit, h = 4);
        translate([0, 0, x_plug]) cylinder(d = bore_d - 0.8, h = plug_l + 0.01);
        translate([0, 0, body_l - 8]) cylinder(d = bore_d - plug_fit, h = 8.01);
        translate([0, 0, body_l]) hull() for (x = [-1, 1])
            translate([x * (flange_w - flange_d) / 2, 0, 0]) cylinder(d = flange_d, h = flange_t);
    }
    translate([0, 0, x_plug - 1]) linear_extrude(plug_l + flange_t + 2) bore2d(guide_d);
    // the pin's groove, across the top of the plug: it also fixes which way up the cap goes in
    translate([-bore_d, pin_y - pin_d / 2, pin_z - (pin_d + 0.15) / 2]) cube([2 * bore_d, bore_d, pin_d + 0.15]);
    // one flat under the plug and the finger rest, to print lying down
    translate([-flange_w, -cap_flat - flange_w, x_plug - 1]) cube([2 * flange_w, flange_w, plug_l + flange_t + 2]);
}
module head(front) translate([0, 0, front]) difference() {
    cylinder(d = head_d, h = head_l);
    translate([0, 0, floor_t]) {
        cylinder(d = slot_d, h = seat_l);
        translate([-slot_d / 2, 0, 0]) cube([slot_d, head_d, seat_l]);
    }
    for (f = [0.25, 0.75])                               // push-out holes, opposite the window: one behind each magnet
        translate([0, 0, floor_t + f * stack]) rotate([90, 0, 0]) cylinder(d = push_d, h = head_d);
    translate([0, 0, head_l - stem_socket]) cylinder(d = stem_d + 0.15, h = stem_socket + 1);
    translate([-head_d, -head_d - head_d / 2 + head_flat, -1]) cube([2 * head_d, head_d, head_l + 2]);
}
module stem(start) translate([0, 0, start]) difference() {
    cylinder(d = stem_d, h = stem_l);
    translate([-stem_d, -stem_d - stem_d / 2 + stem_flat, -1]) cube([2 * stem_d, stem_d, stem_l + 2]);
}
module button(x) translate([0, 0, x]) difference() {
    hull() {
        cylinder(d = body_d, h = btn_t - dome_r);
        translate([0, 0, btn_t - dome_r]) rotate_extrude() intersection() {       // a quarter round on the top edge
            translate([body_d / 2 - dome_r, 0]) circle(r = dome_r);
            square([body_d, dome_r]);
        }
    }
    translate([0, 0, -0.01]) cylinder(d = stem_d + 0.1, h = socket);
}
module spring(len) translate([0, 0, body_l + flange_t]) difference() {
    cylinder(d = spring_od, h = len);
    translate([0, 0, -1]) cylinder(d = spring_od - 1.1, h = len + 2);
}
module moving(front) { head(front); stem(front + head_l - stem_socket); }
// A split collar that pushes onto the barrel near the nose: a part riding up the side is stopped there while the magnet
// carries on back. n notches in the outer edge tell them apart: 1 = flat 18, 2 = flat 22, 3 = cone 20.
module ring(od0, od1, disc = 1.2, h = 4, n = 0) difference() {
    union() {
        cylinder(d1 = od0, d2 = od1, h = disc);
        cylinder(d = body_d + 3.4, h = h);
    }
    translate([0, 0, -1]) linear_extrude(h + 2) oct(body_d - 0.15);
    translate([-0.75, 0, -1]) cube([1.5, od0, h + 2]);
    if (n > 0) for (i = [0 : n - 1])                       // opposite the slit
        rotate([0, 0, 270 + (i - (n - 1) / 2) * 22]) translate([od0 / 2, 0, -1]) cylinder(d = 1.8, h = h + 2);
}
module rings_printed() {
    ring(18, 18, n = 1);                                              // flat, 18 mm
    translate([24, 0, 0]) ring(22, 22, n = 2);                        // flat, 22 mm
    translate([48, 0, 0]) ring(20, body_d + 3.4, disc = 4, n = 3);    // cone, 20 mm
}

// ---- layouts -----------------------------------------------------------------------------------------------------
module body_printed() translate([0, 0, body_d / 2]) rotate([90, 0, 0]) body();
module cap_printed() translate([0, 0, cap_flat]) rotate([90, 0, 0]) cap();
module head_printed() translate([0, 0, head_d / 2 - head_flat]) rotate([90, 0, 0]) head(0);
module stem_printed() translate([0, 0, stem_d / 2 - stem_flat]) rotate([90, 0, 0]) stem(0);
module button_printed() button(0);                     // dome up; the socket's ceiling is a plain bridge
module plate() {
    translate([0, body_l / 2, 0]) body_printed();
    translate([body_d / 2 + 8 + flange_w / 2, (x_plug + body_l + flange_t) / 2, 0]) cap_printed();
    translate([body_d / 2 + flange_w + 24, 0, 0]) button_printed();
    translate([body_d / 2 + flange_w + 44, 0, 0]) head_printed();
    translate([body_d / 2 + flange_w + 58, stem_l / 2, 0]) stem_printed();
    translate([14, -body_l / 2 - 17, 0]) rings_printed();
}

rest_shift = 0;
module rest_hit() intersection() { moving(x_rest - 0.01 + rest_shift); union() { body(); cap(); } }
module eng_hit() intersection() { moving(nose_t + 0.01 - rest_shift); union() { body(); cap(); } }
cap_shift = 0;
module pin_hit() intersection() { pin(); union() { body(); translate([0, 0, cap_shift]) cap(); } }

if (part == "plate") plate();
else if (part == "body") body_printed();
else if (part == "cap") cap_printed();
else if (part == "head") head_printed();
else if (part == "stem") stem_printed();
else if (part == "button") button_printed();
else if (part == "rings") rings_printed();
else if (part == "ring18") ring(18, 18, n = 1);                       // one ring each, for tools/update_3mf.py
else if (part == "ring22") ring(22, 22, n = 2);
else if (part == "ring20") ring(20, body_d + 3.4, disc = 4, n = 3);
else if (part == "rest_hit") rest_hit();
else if (part == "eng_hit") eng_hit();
else if (part == "pin_hit") pin_hit();
