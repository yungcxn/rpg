//! the forge: sparks where strands of smoke cross, a burst that throws glowing plates

const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const volley = @import("volley.zig");
const launch = @import("launch.zig");
const cyborg_drawn = @import("cyborg_drawn");

const float = form_fx.float;
const ground = form_fx.ground;
const blast_art = cyborg_drawn.blast;
const braid = cyborg_drawn.braid;

/// struck off each crossing as the rocket has just passed it
pub fn sparks(c: Canvas, shot: *const flight.Shot, t: usize, level: usize, tail: f64) void {
    if (t <= shot.lit) return;
    const flown = shot.flown(t, tail) - 2;
    var i: usize = 1;
    while (float(i) * braid.crossing[level - 1] < flown) : (i += 1) {
        const spot = shot.spot_at(float(i) * braid.crossing[level - 1]);
        braid.sparks(c, spot, float(t), level, i, shot.lit);
    }
}

/// the star stands behind its foe, off the shell it struck; only what flies wide is in front
pub fn blast(c: Canvas, seen: volley.Seen, part: volley.Part) void {
    const size = (6.6 + float(seen.level)) * seen.big;
    switch (part) {
        .behind => burst.flare(c, .{
            .at = seen.at,
            .size = size,
            .ramp = seen.fire,
            .seed = seen.seed,
            .blown = -112,
            .tongues = 8 + seen.level,
        }, seen.age),
        .before => {
            const big = 0.3 + size * 0.05;
            burst.dust(c, seen.at[0], ground + 2, big, seen.age, blast_art.dust_tones);
            // never back over his head
            const near = seen.at[0] < launch.spots[1] - 14;
            blast_art.plates(c, .{
                .at = seen.at,
                .ground = ground,
                .level = seen.level,
                .seed = seen.seed,
                .only = if (near) 1 else null,
                .back = if (seen.at[0] < launch.spots[1]) 0.5 else 1,
            }, seen.age);
        },
    }
}
