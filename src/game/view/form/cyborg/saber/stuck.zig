//! light left in a body: the splinters of a cloven foe, the stump in a nailed foot

const Saber = @import("../../../../system/weapon/Saber.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const turf = @import("../../../../art/form/cyborg/saber/turf.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const splinters = @import("../../../../art/form/cyborg/saber/splinters.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const SaberFist = @import("Fist.zig");
const bitten = @import("bitten.zig");

const Mark = Saber.Mark;
const wedges = [4][2]f64{ .{ -34, 13 }, .{ 6, 10 }, .{ -62, 11 }, .{ -12, 17 } };
const wedged_most = 190;
const loose_most = 90;

/// each bite of the cleave drives one out of its back; the last one sends them off
pub fn wedged(fist: SaberFist, scratch: *Scratch) void {
    const smear = cleaving(fist) orelse return;
    const gone: ?usize = if (smear.ended) |tick| fist.frames_since(tick, smear.stop) else null;
    // the frames it lets go in belong to the star
    if (gone) |run| if (run < 2 or run > 5) return;
    var key: ?f64 = null;
    var middle: [2]f64 = undefined;
    for (&fist.saber.marks) |*mark| {
        if (!mark.live or mark.kind != .bite or mark.tick < smear.born) continue;
        if (mark.move != fight_form_cyborg_saber.cleaves or mark.nth >= wedges.len) continue;
        // of a crowd only the nearest one shows them
        if (bitten.rank(fist, mark) > 0) continue;
        if (key == null) {
            middle = SaberFist.own(mark.dir, smear.at[0], .{ mark.at[0], mark.at[1] });
            scratch.begin(.{ middle[0] - 80, middle[1] - 80 }, .{ 160, 160 });
        }
        key = @max(key orelse 0, @as(f64, mark.ground) + SaberFist.mob_key);
        wedge(fist, scratch, smear, mark, gone);
    }
    const lowest = key orelse return;
    const floor = if (smear.dir == .right or smear.dir == .left) smear.at[1] - 1 else lowest + 20;
    scratch.lay(fist.pen_of(smear.dir, smear.at[0]), splinters.edges[smear.level], floor);
    fist.pay(lowest + 3 * SaberFist.over, if (gone == null) wedged_most else loose_most);
}

fn cleaving(fist: SaberFist) ?*const Saber.Smear {
    var last: ?*const Saber.Smear = null;
    for (&fist.saber.smears) |*smear| {
        if (!smear.live or smear.move != fight_form_cyborg_saber.cleaves) continue;
        if (last == null or smear.born > last.?.born) last = smear;
    }
    return last;
}

fn wedge(
    fist: SaberFist,
    scratch: *Scratch,
    smear: *const Saber.Smear,
    mark: *const Mark,
    gone: ?usize,
) void {
    const k: usize = mark.nth;
    const age = fist.frames_since(mark.tick, mark.stop);
    const full: f64 = if (smear.notch == 3) 3 else 0;
    const lane = @as(f64, @floatFromInt(k)) - 1;
    const shiver: f64 = if (age > 3 and (age + k) % 2 == 0) 1 else 0;
    var far = 3 + 6 * @min(1, @as(f64, @floatFromInt(age + 1)) / 3) + shiver;
    var aim = wedges[k][0];
    var wide: f64 = 4;
    if (gone) |run| {
        const now: f64 = @floatFromInt(run + 1);
        far += now * 8;
        // from the second level on the rules' own spears take over from them
        if (mark.level > 0 and (k == 3 or run > 2)) return;
        if (mark.level > 0) aim = lane * 4 else wide -= now * 0.5;
    }
    const at = SaberFist.own(mark.dir, smear.at[0], .{ mark.at[0], mark.at[1] });
    const deg = SaberFist.turned(mark.dir, aim);
    const root = cyborg_ink.polar(SaberFist.along(mark.dir, at, 3, lane * 1.5), deg, far);
    const ramp = splinters.ramps[mark.level];
    splinters.splinter(scratch, ramp, root, deg, wedges[k][1] + full, wide, root[1] + 60);
}

// the foot nearer to him, from the side he struck it
fn foot_of(mark: *const Mark, side: f64) [2]f64 {
    const at = [2]f64{ mark.at[0], mark.ground };
    return switch (mark.dir) {
        .right, .left => .{ at[0] + side * 7, at[1] },
        .down, .up => .{ at[0] + side * 6, at[1] },
    };
}

fn by_ring(mark: *const Mark) bool {
    return mark.move == fight_form_cyborg_saber.hammers;
}

pub fn foot(fist: SaberFist, mark: *const Mark, age: usize, scratch: *Scratch) void {
    const mob = mark.mob orelse return;
    const pins = &fist.saber.pins;
    if (mob >= fist.game.mobs.n or !pins.feet.isSet(mob) or !fist.game.mobs.alive(mob)) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    scratch.begin(.{ mark.at[0] - 80, mark.ground - 80 }, .{ 160, 100 });
    if (by_ring(mark)) {
        for ([_]f64{ -1, 1 }) |side| {
            const tall = 15 * ([3]f64{ 0.7, 1.15, 1 })[@min(2, age)];
            const ramp = splinters.ramps[mark.level];
            const at = foot_of(mark, side);
            splinters.splinter(scratch, ramp, at, -90 + side * 8, tall, 5, mark.ground);
        }
    } else {
        // it strains as the foot pulls at it, harder the less is left
        const strain: f64 = if (age > 5 and fist.game.tick % 6 < 2) 1 else 0;
        const tall: f64 = if (pins.left[mob] > 20) 11 else 9;
        turf.stump(scratch, foot_of(mark, -1), mark.level, tall, strain);
    }
    scratch.lay(pen, impact.ramps[mark.level][3], mark.ground);
    fist.pay(mark.ground + SaberFist.mob_key + SaberFist.over, 90);
}

pub fn freed(fist: SaberFist, mark: *const Mark, age: usize, scratch: *Scratch) void {
    if (age > 6) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const at = foot_of(mark, -1);
    if (age < 2) impact.star(pen, .{ at[0], at[1] - 6 }, .{
        .level = mark.level,
        .age = age,
        .aim = -90,
        .seed = mark.seed,
        .floor = mark.ground,
    });
    fist.pay(mark.ground + SaberFist.mob_key + SaberFist.over, 90);
    scratch.begin(.{ at[0] - 80, at[1] - 80 }, .{ 160, 100 });
    turf.breaks(scratch, at, mark.level, age);
    scratch.lay(pen, splinters.edges[mark.level], mark.ground);
    fist.pay(mark.ground + SaberFist.mob_key + 2 * SaberFist.over, 60);
}
