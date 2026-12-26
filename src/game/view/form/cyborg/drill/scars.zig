//! what the drill's blows leave: the turning star, chips and shavings, earth, a scorched way

const Drill = @import("../../../../system/weapon/Drill.zig");
const fight_form_cyborg_drill = @import("../../../../fight/form/cyborg/drill.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const loose_earth = @import("../../../../art/form/cyborg/drill/loose_earth.zig");
const thread = @import("../../../../art/form/cyborg/drill/thread.zig");
const player_form_cyborg = @import("../../../../player/form/cyborg.zig");
const blink = @import("../../../blink.zig");
const borne = @import("borne.zig");
const Bore = @import("Bore.zig");
const float = cyborg_ink.float;

const Mark = Drill.Mark;

// frames the walls of earth stand
const stands = 16;

/// frames since it was left, null: gone
pub fn frames_of(mark: *const Mark, tick: u32) ?usize {
    const age = tick -| mark.tick;
    return if (mark.live and age < Drill.mark_ticks) age / Bore.frame_ticks else null;
}

pub fn draw(turned: Bore, mark: *const Mark, age: usize) void {
    // as he stood then
    var bore = turned;
    bore.dir = mark.dir;
    bore.level = mark.level;
    const at = bore.own(.{ mark.at[0], mark.at[1] });
    switch (mark.kind) {
        .thrust => {
            star(bore, mark, at, age, .{ .size = mark.size });
            stamps(bore, at, mark.ground, age, mark.seed, .{ .n = 5, .up = 2, .lean = -1.4 });
        },
        .bite => {
            star(bore, mark, .{ at[0], at[1] - 1 }, age, .{ .size = 8, .blades = 5 });
            stamps(bore, at, mark.ground, age, mark.seed, .{ .n = 4, .up = 2.2, .lean = -1.8 });
        },
        .land, .last => star(bore, mark, at, age, .{ .size = mark.size, .blades = 7 }),
        .passed => {
            const nth: usize = @intFromFloat(mark.size);
            star(bore, mark, at, age, .{
                .size = 14,
                .blades = 7,
                .ramp = thread.threads[@min(bore.level, nth + bore.level -| 1)],
                .glows_out = if (is_newest(bore, mark)) 0 else 4,
            });
        },
        .stopped => {
            star(bore, mark, at, age, .{
                .size = mark.size,
                .blades = 8,
                .ramp = thread.threads[bore.level],
                .over = true,
            });
            stamps(bore, at, mark.ground, age, mark.seed, .{ .n = 7, .up = 2.4, .lean = -1.8 });
        },
        .struck => struck(bore, mark, at, age),
        .refused => refused(bore, at, age),
        .dug => dug(bore, at, age),
        .burst => burst(bore, mark, at, age),
    }
}

// one great blow is seen at a time: as the next one falls the light of those before it goes out
fn is_newest(bore: Bore, mark: *const Mark) bool {
    for (&bore.drill.marks) |*other| {
        if (other.live and other.kind == mark.kind and other.tick > mark.tick) return false;
    }
    return true;
}

const Star = struct {
    size: f64,
    blades: usize = 6,
    ramp: [4]@TypeOf(thread.amber[0]) = thread.amber,
    glows_out: usize = 0,
    // before whom it struck
    over: bool = false,
};

fn star(bore: Bore, mark: *const Mark, at: [2]f64, age: usize, how: Star) void {
    thread.pinwheel(bore.pen(), bore.apart(at), at, age, .{
        .size = how.size,
        .ramp = how.ramp,
        .blades = how.blades,
        .seed = mark.seed,
        .floor = mark.ground + 7,
        .glows_out = how.glows_out,
    });
    bore.pay(if (how.over) mark.ground + Bore.before else mark.ground - Bore.under);
}

// `at` as the pen draws it: turned back to where that is in the world
fn on_turf(bore: Bore, at: [2]f64) bool {
    const there = bore.own(at);
    return Bore.turf_at(.{ @floatCast(there[0]), @floatCast(there[1]) }).tuft != null;
}

// the earth his feet throw back; the mark is as far ahead of him as his blow
const Stamp = struct { n: usize, up: f64, lean: f64 };

fn stamps(bore: Bore, at: [2]f64, ground: f64, age: usize, seed: usize, how: Stamp) void {
    const way = bore.ahead();
    const far = Drill.tip_px;
    const feet = [2]f64{ at[0] - far * way[0], ground - far * way[1] };
    if (!bore.on_earth(feet)) return;
    cyborg_ink.clods(bore.pen(), feet, age, seed, .{
        .ground = feet[1],
        .n = how.n,
        .up = how.up,
        .lean = bore.lean(how.lean),
    });
    bore.pay(feet[1] + Bore.before);
}

fn struck(bore: Bore, mark: *const Mark, at: [2]f64, age: usize) void {
    const forks = mark.size > 0 and is_newest(bore, mark);
    const level = if (forks) bore.level else @min(bore.level, 1);
    thread.chips(bore.pen(), at, age, .{
        .level = level,
        .aim = bore.back(-135),
        .seed = @as(usize, mark.seed) * 13,
        .ground = mark.ground,
    });
    bore.pay(mark.ground + Bore.before);
}

// water or boards: the bit scratches, no earth comes up
fn refused(bore: Bore, at: [2]f64, age: usize) void {
    cyborg_ink.sparks(bore.pen(), .{ at[0] + 6, at[1] - 2 }, age, 3, .{
        .ground = at[1],
        .n = 5,
        .aim = -90,
        .fan = 60,
        .speed = 3,
        .life = 8,
    });
    bore.pay(at[1] + Bore.before);
}

const opened_by = 3;

fn dug(bore: Bore, at: [2]f64, age: usize) void {
    if (age >= loose_earth.dug_frames) return;
    // open before he falls in
    loose_earth.hole(bore.pen(), at, age + opened_by);
    bore.pay_under(bore.on_grass());
    loose_earth.thrown_back(bore.pen(), at, .{
        .age = age,
        .level = bore.level,
        .back = bore.back(-120),
        .grass = on_turf(bore, at),
    });
    bore.pay(at[1] + Bore.before);
}

fn burst(bore: Bore, mark: *const Mark, at: [2]f64, age: usize) void {
    if (age >= loose_earth.burst_frames) return;
    const hop = mark.size < 1;
    const air: u32 = if (hop) fight_form_cyborg_drill.hop_air else fight_form_cyborg_drill.leap_air;
    const how: loose_earth.Burst = .{
        .age = age,
        .level = bore.level,
        .size = mark.size,
        .lands = air / Bore.frame_ticks - 1,
        .grass = on_turf(bore, at),
    };
    const scratch = bore.apart(at);
    loose_earth.burst(bore.pen(), scratch, at, how, .front);
    bore.pay(at[1] + Bore.before);
    // he hangs before its far half as long as it is all there
    const arms = &bore.game.player.arms;
    const hangs = arms.lift > 0 and arms.deep == 0 and !blink.off(bore.game);
    if (age < stands and hangs) {
        const worn = player_form_cyborg.body_level(&bore.game.player);
        bore.cover.add_body(bore.purse.layer, bore.body, worn);
    }
    loose_earth.opened(bore.pen(), scratch, at, how);
    loose_earth.burst(bore.pen(), scratch, at, how, .behind);
    // the hole alone lies under who stands on it
    bore.pay_under(if (age < stands) at[1] - Bore.before else bore.on_grass());
}

/// the grass he flew over, the earth where he left it and where he braked
pub fn flown(turned: Bore) void {
    const flight = &turned.drill.flown;
    const gone = turned.game.tick -| flight.tick;
    if (!flight.live) return;
    var bore = turned;
    bore.dir = flight.dir;
    bore.level = flight.level;
    const age = gone / Bore.frame_ticks;
    const pen = bore.pen();
    const from = bore.own(.{ flight.from[0], flight.from[1] });
    const to = bore.own(.{ flight.to[0], flight.to[1] });
    const way = bore.ahead();
    const long = @abs(to[0] - from[0]) + @abs(to[1] - from[1]) + 10;
    const grass = on_turf(bore, from);
    var far: f64 = 0;
    while (far < long) : (far += 1) {
        const at = [2]f64{ from[0] + way[0] * far, from[1] + way[1] * far + 1 };
        if (!bore.on_earth(at)) continue;
        const along: usize = @intFromFloat(@max(0, if (bore.upright()) at[1] else at[0]));
        loose_earth.furrow(pen, at, far, along, age, .{
            .level = bore.level,
            .upright = bore.upright(),
            .grass = grass,
        });
    }
    bore.pay_under(bore.on_grass());
    thrown(bore, from, age, -1.8);
    const braked = fight_form_cyborg_drill.flies / Bore.frame_ticks;
    if (cyborg_ink.since(age, braked)) |after| {
        thrown(bore, .{ to[0] + 8 * way[0], to[1] + 4 * way[1] }, after, 1.4);
        // the light he gathered on the way jumps off the tip as he brakes
        if (bore.level == 2 and after > 2) if (borne.grip_of(turned)) |grip| {
            const tip = borne.tip_of(grip);
            const aim: f64 = if (!bore.upright()) 0 else 90 * way[1];
            thread.forks(pen, tip, after - 3, 3, aim, 5);
            bore.pay(turned.feet_key + Bore.before);
        };
    }
}

fn thrown(bore: Bore, at: [2]f64, age: usize, lean: f64) void {
    if (!bore.on_earth(at)) return;
    const back: f64 = if (lean < 0) -1 else 1;
    const pen = bore.pen();
    cyborg_ink.clods(pen, .{ at[0] + bore.lean(6 * back), at[1] }, age, 71, .{
        .ground = at[1],
        .n = 8,
        .up = 3,
        .lean = bore.lean(lean),
        .grass = on_turf(bore, at),
    });
    loose_earth.dust(pen, .{ at[0] + bore.lean(4 * back), at[1] }, age, 2.6);
    bore.pay(at[1] + Bore.before);
}

/// px of light it throws round it by night, 0: none
pub fn flash(mark: *const Mark, age: usize) f32 {
    const wide: f32, const frames: usize = switch (mark.kind) {
        .thrust, .land, .last, .passed => .{ 22 + mark.size, 6 },
        .stopped => .{ 40, 7 },
        .bite => .{ 24, 4 },
        .burst => return 1.5 * lifts_grass(mark, age),
        .refused, .dug, .struck => return 0,
    };
    return wide * fades(age, frames);
}

/// half as wide as the grass a burst lifts a step, as in the strips
pub fn lifts_grass(mark: *const Mark, age: usize) f32 {
    const level: f32 = @floatFromInt(mark.level);
    return (30 + 12 * level) * mark.size * fades(age, 14);
}

fn fades(age: usize, frames: usize) f32 {
    return @floatCast(@max(0, 1 - float(age) / float(frames)));
}
