// ============================================================================
// Parametric Automotive Tire with Hexagram/Star Off-Road Tread (OpenSCAD)
// Standard format: [Section Width mm] / [Aspect Ratio %] R [Rim Diameter in]
// ============================================================================

/* [Tire Size] */
// Section width in mm (e.g., 175 compact, 225 sedan, 265-315 truck/SUV)
Tire_Width_mm = 265;       // [135:5:405]
// Aspect ratio %: sidewall height = width * (aspect / 100)
Aspect_Ratio = 70;         // [25:5:95]
// Wheel rim diameter in inches
Rim_Diameter_in = 17;      // [12:0.5:26]
// Overall output scale (1.0 = full size mm, 0.1 = 1:10 scale, etc.)
Output_Scale = 1.0;        // [0.05:0.05:2.0]

/* [Carcass & Profile] */
// Ratio of tread width to total section width
Tread_Width_Ratio = 0.82;  // [0.60:0.01:0.94]
// Sidewall bulge factor (1.0 = standard rounded bulge)
Sidewall_Bulge = 1.06;     // [0.85:0.01:1.25]
// Crown arc height across the center of the tread (mm)
Crown_Height_mm = 2.0;     // [0:0.5:8]
// Carcass wall thickness (mm)
Wall_Thickness_mm = 12.0;  // [4:0.5:25]

/* [Tread Pattern] */
// Target pitch per star cycle along circumference (mm)
Target_Pitch_mm = 74.0;    // [35:1:130]
// Tread lug relief height above the outer carcass (mm)
Lug_Height_mm = 9.0;       // [2:0.5:22]
// Recess depth for inner hex/triangle pockets & shoulder sipes (mm)
Pocket_Depth_mm = 4.5;     // [1:0.5:12]
// Add upper-sidewall side-biter blocks
Include_Sidebiters = true;

/* [Render Quality] */
// Override $fn (0 = automatic based on tire size)
FN_Override = 0;           // [0:4:180]

// --- Derived Dimensions (mm) ---
MM_PER_INCH = 25.4;
r_rim = (Rim_Diameter_in * MM_PER_INCH) / 2.0;
h_side = Tire_Width_mm * (Aspect_Ratio / 100.0);
r_outer = r_rim + h_side;
r_mid = (r_rim + r_outer) / 2.0;
half_w = Tire_Width_mm / 2.0;
tread_w = Tire_Width_mm * Tread_Width_Ratio;
half_tread_w = tread_w / 2.0;

circumference = 2 * PI * r_outer;
num_repeats = max(10, round(circumference / Target_Pitch_mm));
step_angle = 360.0 / num_repeats;
pitch = circumference / num_repeats;

fn_circ = (FN_Override > 0) ? FN_Override : max(48, min(160, round(circumference / 22)));

// Cross-section profile points in (radius_mm, z_offset_mm)
function carcass_profile() =
    let(
        r_bead_top = r_rim + min(14, h_side * 0.14),
        r_bead_bot = r_rim - 1.5,
        z_bead = half_w * 0.78,
        z_side = half_w * Sidewall_Bulge,
        r_sh = r_outer - Lug_Height_mm * 0.45,
        z_sh = half_tread_w,
        r_cr = r_outer + Crown_Height_mm - Lug_Height_mm * 0.35
    )
    [
        [r_sh,  z_sh],
        [r_cr,  z_sh * 0.5],
        [r_cr + Crown_Height_mm * 0.25, 0],
        [r_cr, -z_sh * 0.5],
        [r_sh, -z_sh],
        [r_mid, -z_side],
        [r_bead_top, -z_bead],
        [r_bead_bot, -z_bead * 0.94],
        [r_bead_bot, -z_bead * 0.82],
        [r_bead_top + Wall_Thickness_mm * 0.4, -z_bead * 0.80],
        [r_mid - Wall_Thickness_mm, -max(0, z_side - Wall_Thickness_mm)],
        [r_outer - Wall_Thickness_mm, -z_sh * 0.92],
        [r_outer - Wall_Thickness_mm,  z_sh * 0.92],
        [r_mid - Wall_Thickness_mm,  max(0, z_side - Wall_Thickness_mm)],
        [r_bead_top + Wall_Thickness_mm * 0.4,  z_bead * 0.80],
        [r_bead_bot,  z_bead * 0.82],
        [r_bead_bot,  z_bead * 0.94],
        [r_bead_top,  z_bead],
        [r_mid,  z_side]
    ];

// 2D Hexagram (Star of David) solid outer shape
module hexagram_outer(rad) {
    union() {
        rotate([0, 0, 0])   circle(r = rad, $fn = 3);
        rotate([0, 0, 180]) circle(r = rad, $fn = 3);
    }
}

// 2D Cutouts inside the hexagram: 6 outer triangle points + 1 center hexagon
module hexagram_cutouts(rad) {
    // Center hex recess
    circle(r = rad * 0.21, $fn = 6);

    // 6 triangular point recesses
    for (a = [0 : 60 : 300]) {
        rotate([0, 0, a])
            translate([rad * 0.68, 0, 0])
                circle(r = rad * 0.16, $fn = 3);
    }
}

// 2D D-shaped intermediate block between adjacent stars (nested into the waist)
module intermediate_d_block(w, h) {
    hull() {
        translate([-w * 0.25, 0]) square([w * 0.5, h], center = true);
        translate([w * 0.18, 0])  circle(r = h * 0.46, $fn = 16);
    }
}

// 2D Slotted shoulder lug block
module shoulder_lug_2d(len_x, wid_y) {
    difference() {
        // Slightly tapered outer block
        hull() {
            translate([0, -wid_y * 0.35]) square([len_x * 0.86, wid_y * 0.30], center = true);
            translate([0,  wid_y * 0.35]) square([len_x, wid_y * 0.30], center = true);
        }
        // Central Y-groove / sipe
        translate([0, -wid_y * 0.05])
            square([len_x * 0.22, wid_y * 0.85], center = true);
        // Inner pocket triangle
        translate([0, -wid_y * 0.28])
            rotate([0, 0, 90])
                circle(r = min(len_x, wid_y) * 0.16, $fn = 3);
    }
}

// Single repeating tread cell in local:
//   x = axial width across tire, y = circumferential pitch direction, z = radial outward
module tread_cell() {
    lug_z = Lug_Height_mm + Crown_Height_mm + 1.5;
    star_r = min(half_tread_w * 0.46, pitch * 0.43);

    // 1. Center Interlocking Star Block
    difference() {
        translate([0, 0, -1.0])
            linear_extrude(height = lug_z, convexity = 6)
                hexagram_outer(star_r);
        translate([0, 0, lug_z - Pocket_Depth_mm - 1.0])
            linear_extrude(height = Pocket_Depth_mm + 1.5, convexity = 6)
                hexagram_cutouts(star_r);
    }

    // 2. Intermediate D-shaped blocks flanking the waist between stars (both sides)
    d_w = half_tread_w * 0.30;
    d_h = pitch * 0.26;
    for (side = [-1, 1]) {
        translate([side * (half_tread_w * 0.56), pitch * 0.50, -1.0])
            rotate([0, 0, side == 1 ? 180 : 0])
                difference() {
                    linear_extrude(height = lug_z * 0.96, convexity = 4)
                        intermediate_d_block(d_w, d_h);
                    translate([0, 0, lug_z * 0.96 - Pocket_Depth_mm])
                        linear_extrude(height = Pocket_Depth_mm + 1.0, convexity = 4)
                            scale([0.45, 0.45])
                                intermediate_d_block(d_w, d_h);
                }
    }

    // 3. Outer Shoulder Lugs (2 per pitch per side, staggered)
    sh_len = pitch * 0.40;
    sh_wid = half_tread_w * 0.44;
    for (side = [-1, 1]) {
        for (idx = [0, 1]) {
            y_pos = (idx == 0) ? 0 : pitch * 0.50;
            translate([side * (half_tread_w * 0.84), y_pos, -1.0])
                rotate([0, 0, side == 1 ? -90 : 90])
                    linear_extrude(height = lug_z * 0.98, convexity = 6)
                        shoulder_lug_2d(sh_len, sh_wid);

            // Optional upper-sidewall side-biter tabs
            if (Include_Sidebiters) {
                translate([side * (half_tread_w * 1.04), y_pos + pitch * 0.12, -Lug_Height_mm * 0.45])
                    rotate([0, side * 55, 0])
                        linear_extrude(height = Lug_Height_mm * 0.55, convexity = 2)
                            square([sh_wid * 0.42, sh_len * 0.55], center = true);
            }
        }
    }
}

// Full Tire Assembly
module parametric_tire() {
    scale([Output_Scale, Output_Scale, Output_Scale]) {
        // Carcass
        rotate_extrude($fn = fn_circ)
            polygon(points = carcass_profile());

        // Tread cells wrapped circumferentially
        for (i = [0 : num_repeats - 1]) {
            angle = i * step_angle;
            rotate([0, 0, angle])
                translate([r_outer - Lug_Height_mm * 0.35, 0, 0])
                    rotate([0, 90, 90])
                        tread_cell();
        }
    }
}

parametric_tire();
