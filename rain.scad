// ==========================================
// Oreo-Style Symbol Tire Tread (Realistic Profile + Rotations + Connecting Line)
// ==========================================

/* [Tire Dimensions] */
tire_radius        = 40;     // Outer radius of the base tire (mm)
tire_width         = 28;     // Width of the tire (mm)
inner_bore         = 28;     // Inner rim/hole radius (mm)
indent_depth       = 1.6;    // How deep the symbols are cut into the tire (mm)
shoulder_bevel     = 2.2;    // Rounded edge radius on tire shoulders (mm)
crown_height       = 0.6;    // Slight center crown across tread width (mm)

/* [Tread Pattern (3x4 Shifted Blocks)] */
rows               = 3;      // Across tire width
cols_per_block     = 4;      // Symbols per block around circumference
num_blocks         = 8;      // How many 3x4 blocks fit around the tire (total cols = 32)
symbol_scale       = 0.068;  // Scale of each small symbol (base symbol diameter = 100)
row_shift          = 0.5;    // 0.5 = brick/Oreo half-step stagger on alternate rows
row_spacing        = 8.5;    // Distance between rows across the tire width (mm)
block_gap_deg      = 0;      // Extra angular gap between 3x4 blocks (degrees)

/* [Symbol Rotation & Connecting Line] */
random_rot_max     = 45;     // Max +/- rotation angle per symbol (degrees; 0 = none)
seed               = 42;     // Change seed for a different repeatable rotation set
connect_line       = true;   // Connect symbols along each row with a continuous groove
connect_line_width = 1.1;    // Width of connecting line groove (mm)
connect_line_depth = 0.9;    // Depth of connecting line groove (mm)

$fn = 64; // Smoothness of circles (increase to 96 or 128 for final STL export)

// Deterministic pseudo-random helper returning [-1, 1] for a given (row, col, seed)
function sym_rand(r, c, s) =
    let(h = sin(r * 127.1 + c * 311.7 + s * 74.7) * 43758.5453)
    (h - floor(h)) * 2 - 1;

// ------------------------------------------
// 1. 2D Fork / Comb Motif (pointing +Y)
// ------------------------------------------
module fork_motif() {
    // Handle stem
    translate([-2, -16]) square([4, 16]);
    // Horizontal crossbar
    translate([-13, -1]) square([26, 4]);
    // 4 Vertical tines
    for (x = [-13, -5, 3, 11]) {
        translate([x, 0]) square([4, 16]);
    }
}

// ------------------------------------------
// 2. Full 2D Symbol (Diameter = 100 units)
// ------------------------------------------
module oreo_symbol_2d() {
    // Outer ring
    difference() {
        circle(r = 50);
        circle(r = 45.5);
    }

    // Inner ring
    difference() {
        circle(r = 22);
        circle(r = 18.5);
    }

    // Center fork motif (hanging down inside inner ring)
    translate([0, -2]) scale([0.85, 0.85]) rotate([0, 0, 180]) fork_motif();

    // 4 Outer diagonal stems + forks at 45, 135, 225, 315 degrees
    // Top-Right (45 deg): Outward fork
    rotate([0, 0, -45]) {
        translate([-2, 20]) square([4, 14]);
        translate([0, 32]) scale([0.9, 0.9]) fork_motif();
    }

    // Bottom-Left (225 deg): Outward fork
    rotate([0, 0, 135]) {
        translate([-2, 20]) square([4, 14]);
        translate([0, 32]) scale([0.9, 0.9]) fork_motif();
    }

    // Top-Left (135 deg): Inward fork
    rotate([0, 0, 45]) {
        translate([-2, 34]) square([4, 14]);
        translate([0, 32]) scale([0.9, 0.9]) rotate([0, 0, 180]) fork_motif();
    }

    // Bottom-Right (315 deg): Inward fork
    rotate([0, 0, -135]) {
        translate([-2, 34]) square([4, 14]);
        translate([0, 32]) scale([0.9, 0.9]) rotate([0, 0, 180]) fork_motif();
    }
}

// ------------------------------------------
// 3. Realistic Tire Carcass (Crown + Beveled Shoulders)
// ------------------------------------------
module realistic_tire_body() {
    b = min(shoulder_bevel, tire_width / 3, (tire_radius - inner_bore) / 2);
    half_w = tire_width / 2;
    steps = 12;

    difference() {
        rotate_extrude(convexity = 4) {
            hull() {
                for (i = [0 : steps]) {
                    t = i / steps; // -1 (left edge) to +1 (right edge)
                    u = t * 2 - 1;
                    z_pos = u * (half_w - b);
                    r_crown = tire_radius + crown_height * (1 - u * u) - b;
                    translate([r_crown, z_pos])
                        circle(r = b);
                }
            }
        }

        // Inner bore hole
        cylinder(h = tire_width + 4, r = inner_bore, center = true);
    }
}

// ------------------------------------------
// 4. Single Indented Cutter on Tire Surface
// ------------------------------------------
module tread_cutter(rot_deg = 0) {
    // Starts slightly outside tire_radius (+crown_height + 0.5mm) and cuts inward
    cut_start_r = tire_radius + crown_height + 0.5;
    cut_depth = indent_depth + crown_height + 0.5;

    translate([cut_start_r - cut_depth, 0, 0])
        rotate([0, 90, 0])
            linear_extrude(height = cut_depth)
                rotate([0, 0, rot_deg])
                    scale([symbol_scale, symbol_scale])
                        oreo_symbol_2d();
}

// ------------------------------------------
// 5. Connecting Groove Along Each Row
// ------------------------------------------
module row_connecting_line(z_pos) {
    u = z_pos / max(1, (tire_width / 2));
    surface_r = tire_radius + crown_height * (1 - u * u);
    groove_r = surface_r - connect_line_depth;

    translate([0, 0, z_pos])
        rotate_extrude(convexity = 2)
            translate([groove_r, -connect_line_width / 2])
                square([connect_line_depth + 1.0, connect_line_width]);
}

// ------------------------------------------
// 6. Shifted 3x4 Block Array Around Tire
// ------------------------------------------
module tire_tread_cutters() {
    block_angle = 360 / num_blocks;
    col_angle = (block_angle - block_gap_deg) / cols_per_block;

    for (r = [0 : rows - 1]) {
        z_pos = (r - (rows - 1) / 2) * row_spacing;
        angle_offset = (r % 2 == 1) ? (col_angle * row_shift) : 0;

        if (connect_line) {
            row_connecting_line(z_pos);
        }

        for (b = [0 : num_blocks - 1]) {
            base_angle = b * block_angle;

            for (c = [0 : cols_per_block - 1]) {
                global_col = b * cols_per_block + c;
                rot_deg = sym_rand(r, global_col, seed) * random_rot_max;

                rotate([0, 0, base_angle + c * col_angle + angle_offset])
                    translate([0, 0, z_pos])
                        tread_cutter(rot_deg = rot_deg);
            }
        }
    }
}

// ------------------------------------------
// 7. Complete Tire Assembly
// ------------------------------------------
module oreo_tire_realistic() {
    difference() {
        realistic_tire_body();
        tire_tread_cutters();
    }
}

oreo_tire_realistic();
