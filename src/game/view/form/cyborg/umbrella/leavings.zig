//! what went off at the umbrella lately: blows on the cloth, hits, drops burst, dust of a step

const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const caught = @import("../../../../art/form/cyborg/umbrella/caught.zig");
const cloth = @import("../../../../art/form/cyborg/umbrella/cloth.zig");
const flower = @import("../../../../art/form/cyborg/umbrella/flower.zig");
const umbrella_glow = @import("../../../../art/form/cyborg/umbrella/glow.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const Umbrella = @import("../../../../system/weapon/Umbrella.zig");
const hand_grip = @import("../hand_grip.zig");
const float = cyborg_ink.float;

const Mark = Umbrella.Mark;

const frame_ticks = 2;
const dent_frames = 7;
const warm = cloth.spans[0..4];
const window = [2]usize{ 160, 128 };

/// frames since it was left, null: gone
pub fn frames_of(mark: *const Mark, tick: u32) ?usize {
    const age = tick -| mark.tick;
    return if (mark.live and age < Umbrella.mark_ticks) age / frame_ticks else null;
}

/// how far the last blow still presses the cloth in, 1 as it lands
pub fn dent(state: *const Umbrella, tick: u32) f64 {
    var most: f64 = 0;
    for (&state.marks) |*mark| switch (mark.kind) {
        .kept, .full, .blocked => {
            const age = frames_of(mark, tick) orelse continue;
            most = @max(most, 1 - float(age) / dent_frames);
        },
        .washed, .push, .hit, .last, .flower, .splash, .spent, .saw, .burst => {},
    };
    return most;
}

pub fn draw(pen: anytype, scratch: *Scratch, mark: *const Mark, age: usize) void {
    const at: [2]f64 = .{ mark.at[0], mark.at[1] };
    const ground: f64 = mark.ground;
    const level = @as(usize, mark.level) + 1;
    const ahead = mark.dir.ahead();
    const along: [2]f64 = .{ ahead[0], ahead[1] };
    const heading = hand_grip.turned(mark.dir, 0);
    const seed: usize = mark.seed;
    scratch.begin(.{ at[0] - window[0] / 2, at[1] - window[1] / 2 }, window);
    const blow = blow_of(mark, age);
    const star: umbrella_glow.Pop = .{
        .ground = ground,
        .seed = seed,
        .size = 9,
        .colors = warm,
        .level = level,
    };
    switch (mark.kind) {
        .kept => caught.kept(pen, scratch, at, blow),
        .full => {
            caught.kept(pen, scratch, at, blow);
            umbrella_glow.motes(pen, at, age, .{
                .ground = ground,
                .seed = seed,
                .level = 1,
                .n = 6,
            });
        },
        .blocked => caught.stopped(pen, scratch, at, blow),
        .washed => umbrella_glow.motes(pen, at, age, .{
            .ground = ground,
            .seed = seed,
            .level = 1,
            .n = 2 * @as(usize, mark.n) + 2,
        }),
        .push => pushed(pen, at, along, age, seed),
        .hit => bursts(pen, scratch, at, age, star, 10, heading),
        .last => bursts(pen, scratch, at, age, star, 11, heading),
        .flower => flower.blooms(pen, scratch, .{ at[0], ground }, age, .{
            .seed = seed,
            .level = level,
        }),
        .splash => bursts(pen, scratch, at, age, dewy(star), 9, heading),
        .spent => umbrella_glow.pop(pen, scratch, at, age, sized(dewy(star), 5)),
        .saw => umbrella_glow.pop(pen, scratch, at, age, sized(dewy(star), 7)),
        .burst => bursts(pen, scratch, at, age, dewy(star), 11, heading),
    }
}

/// the earth his heels throw as the slack cloth stops a blow, apart: it may lie behind him
pub fn ploughs(pen: anytype, mark: *const Mark, age: usize) void {
    caught.ploughed(pen, blow_of(mark, age));
}

fn blow_of(mark: *const Mark, age: usize) caught.Blow {
    const ahead = mark.dir.ahead();
    const along: [2]f64 = .{ ahead[0], ahead[1] };
    const spot = Umbrella.cloth_spots.get(mark.dir);
    const level = @as(usize, mark.level) + 1;
    return .{
        .feet = .{ mark.at[0] - spot[0], mark.ground - along[1] * Umbrella.cloth_px },
        .along = along,
        .heading = hand_grip.turned(mark.dir, 0),
        .age = age,
        .seed = mark.seed,
        .size = 6 + float(level),
        .level = level,
    };
}

/// px of light a mark throws on the grass round it, 0: none
pub fn flash(mark: *const Mark, age: usize) f32 {
    const wide: f32 = switch (mark.kind) {
        .kept, .full, .splash => 26,
        .last => 28,
        .flower => 34,
        .saw => 30,
        .burst => 52,
        .hit => 20,
        .blocked, .washed, .push, .spent => return 0,
    };
    const frames = 6;
    if (age >= frames) return 0;
    return wide * @as(f32, @floatCast(1 - float(age) / frames));
}

fn sized(star: umbrella_glow.Pop, size: f64) umbrella_glow.Pop {
    var out = star;
    out.size = size;
    return out;
}

fn dewy(star: umbrella_glow.Pop) umbrella_glow.Pop {
    var out = star;
    out.colors = &cloth.dew;
    return out;
}

fn bursts(
    pen: anytype,
    scratch: *Scratch,
    at: [2]f64,
    age: usize,
    star: umbrella_glow.Pop,
    size: f64,
    heading: f64,
) void {
    umbrella_glow.pop(pen, scratch, at, age, sized(star, size));
    cyborg_ink.sparks(pen, at, age, star.seed, .{
        .ground = star.ground,
        .n = 5,
        .aim = heading - 20,
        .fan = 60,
        .colors = star.colors,
    });
}

// dust and clods where his feet pushed off
fn pushed(pen: anytype, feet: [2]f64, along: [2]f64, age: usize, seed: usize) void {
    const at = [2]f64{ feet[0] - 5 * along[0], feet[1] - 5 * along[1] };
    cyborg_ink.puff(pen, at[0], at[1] - 1, 2.6, age, 13, seed, at[1] + 1);
    cyborg_ink.clods(pen, at, age, seed, .{
        .ground = at[1],
        .n = 3,
        .up = 1.8,
        .out = 0.8,
        .lean = -along[0],
        .grass = true,
        .rest = 6,
    });
}
