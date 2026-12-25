//! where a rocket ended: the star behind its foe, dust and glowing plates before it, burnt grass

const palette = @import("palette");
const Layer = @import("../../../fight/Layer.zig");
const Rockets = @import("../../../../system/weapon/Rockets.zig");
const blast = @import("../../../../art/form/cyborg/rockets/blast.zig");
const hull = @import("../../../../art/form/cyborg/rockets/hull.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const Purse = @import("../Purse.zig");

const Rocket = Rockets.Rocket;
const frame_ticks = Rockets.frame_ticks;
const float = cyborg_ink.float;

const star_most = 170;
const loose_most = 160;
const behind = 0.5;
const before = 1.5;
// up and a little back to where it came from
const blown_deg = 22;
const flash_frames = 7;
// no plate flies back over him from one that burst so near
const clear_px = 112;
// straight above or below him they fly to both sides
const beside_px = 12;

/// frames since its bang, null: it flies still
fn age_of(rocket: *const Rocket, tick: u32) ?usize {
    return if (rocket.phase == .spent) (tick -% rocket.bang) / frame_ticks else null;
}

fn size_of(rocket: *const Rocket) f64 {
    const own = 6.6 + float(@as(usize, rocket.level) + 1);
    if (rocket.stood) return own * 0.75;
    return if (rocket.last and rocket.level > 0) own * 1.2 else own;
}

// over the crater, whichever way it came
fn at_of(rocket: *const Rocket) [2]f64 {
    return .{ rocket.goal[0], rocket.ground()[1] - rocket.goal[2] };
}

pub fn star(purse: *Purse, scratch: *Scratch, rocket: *const Rocket, tick: u32) void {
    const age = age_of(rocket, tick) orelse return;
    if (age > blast.flare_frames) return;
    const side: f64 = if (rocket.goal[0] < rocket.hang[0]) 1 else -1;
    blast.flare(purse.layer.pen(), scratch, .{
        .at = at_of(rocket),
        .size = size_of(rocket),
        .ramp = hull.fires[rocket.level],
        .seed = seed_of(rocket),
        .blown = -90 + side * blown_deg,
        .tongues = 9 + @as(usize, rocket.level),
    }, age);
    purse.pay(rocket.ground()[1] - behind, star_most, .{});
}

fn seed_of(rocket: *const Rocket) usize {
    return (@as(usize, rocket.nth) + @as(usize, rocket.volley) * 5) * 7 + 3;
}

pub fn loose(purse: *Purse, rocket: *const Rocket, tick: u32) void {
    const age = age_of(rocket, tick) orelse return;
    if (age > blast.plate_frames) return;
    const ground = rocket.ground();
    const pen = purse.layer.pen();
    const seed = seed_of(rocket);
    const big = 0.3 + size_of(rocket) * 0.05;
    blast.dust(pen, ground[0], ground[1] + 2, big, age, seed, blast.dust_tones);
    const off = ground[0] - rocket.from[0];
    const away: f64 = if (off < 0) -1 else 1;
    const near = @abs(off) < clear_px and @abs(off) > beside_px;
    blast.plates(pen, .{
        .at = at_of(rocket),
        .ground = ground[1],
        .level = @as(usize, rocket.level) + 1,
        .seed = seed,
        .only = if (near) away else null,
    }, age);
    purse.pay(ground[1] + before, loose_most, .{});
}

pub fn scorch(purse: *Purse, rocket: *const Rocket, tick: u32) void {
    const age = age_of(rocket, tick) orelse return;
    const ground = rocket.ground();
    blast.scorch(Dashed{ .pen = purse.layer.pen().in_light(&.{.orange}) }, .{
        .x = ground[0],
        .y = ground[1],
        .r = 5 + 1.6 * float(@as(usize, rocket.level) + 1),
        .life = Rockets.left_ticks / frame_ticks,
        .seed = rocket.nth,
    }, age);
}

// what lies on the grass in dashes of two px: half the sprites lone ones cost
const Dashed = struct {
    pen: Layer.Pen,

    pub fn put(dashed: Dashed, x: f64, y: f64, color: palette.Color) void {
        dashed.pen.put(x, y, color);
    }

    pub fn kept(dashed: Dashed, x: f64, y: f64, share: f64) bool {
        return dashed.pen.kept(@floor(x / 2), y, share);
    }
};

/// the share of its light left, 0: none
pub fn flash(rocket: *const Rocket, tick: u32) f32 {
    const age = age_of(rocket, tick) orelse return 0;
    if (age >= flash_frames) return 0;
    return @floatCast(1 - float(age) / flash_frames * 0.6);
}

/// px round it: who stands there is lit, the grass a step up
pub fn lights_px(rocket: *const Rocket) f32 {
    return @floatFromInt(28 + 6 * (@as(u8, rocket.level) + 1));
}

pub fn lifts_px(rocket: *const Rocket) f32 {
    return @floatFromInt(14 + 4 * (@as(u8, rocket.level) + 1));
}
