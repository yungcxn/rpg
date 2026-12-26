//! what the saber's bites leave on the world: a foe printed black and white, stars, torn earth

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const combat = @import("../../../../fight/combat.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const splinters = @import("../../../../art/form/cyborg/saber/splinters.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const view_mob = @import("../../../mob.zig");
const SaberFist = @import("Fist.zig");
const grass = @import("grass.zig");
const stuck = @import("stuck.zig");
const saw_ring = @import("saw_ring.zig");

const Mark = Saber.Mark;
const star_most = 220;
const crown_most = 460;
const nova_most = 460;
const bits_most = 80;

fn frames_of(fist: SaberFist, mark: *const Mark) ?usize {
    if (!mark.live or fist.game.tick - mark.tick >= Saber.mark_ticks) return null;
    return fist.frames_since(mark.tick, mark.stop);
}

pub fn add(fist: SaberFist, scratch: *Scratch) void {
    for (&fist.saber.marks) |*mark| {
        const age = frames_of(fist, mark) orelse continue;
        switch (mark.kind) {
            .bite, .last, .spear, .rip, .ball => bite(fist, mark, age, scratch),
            .boot => if (mark.mob != null) bite(fist, mark, age, scratch),
            .thrown_off => saw_ring.off(fist, mark, age),
            .crown, .burst => crown(fist, mark, age, scratch),
            .soil, .torn => soil(fist, mark, age),
            .ring => grass.ring(fist, mark, age),
            .pin => stuck.foot(fist, mark, age, scratch),
            .freed => stuck.freed(fist, mark, age, scratch),
            .leaps, .lands, .slides, .heels, .rut => {},
        }
        grass.under(fist, mark, age);
    }
    stuck.wedged(fist, scratch);
    spears(fist, scratch);
}

pub fn key_of(mark: *const Mark) f64 {
    return mark.ground + SaberFist.mob_key;
}

fn last_aim(mark: *const Mark) f64 {
    // the wheel throws them out behind him, the turn strikes the one at his back first
    if (mark.move == fight_form_cyborg_saber.rolls) return -140;
    if (mark.move == fight_form_cyborg_saber.turns) return if (mark.nth == 0) 190 else -14;
    if (mark.move == fight_form_cyborg_saber.hews) return -14;
    if (has_nova(mark.move)) return -20;
    return if (mark.nth > 0) 12 else 0;
}

fn aim_of(mark: *const Mark) f64 {
    const deg: f64 = switch (mark.kind) {
        .rip => -110,
        .last => last_aim(mark),
        .bite => if (whole_bite(mark)) last_aim(mark) else -20,
        .soil, .spear, .crown, .burst, .pin, .torn => -20,
        .freed, .ring, .boot, .ball, .thrown_off => -20,
        .leaps, .lands, .slides, .heels, .rut => 0,
    };
    return SaberFist.turned(mark.dir, deg);
}

// the cleave has its spears and the widest smear: a star is all a frame has left for it
fn has_nova(move: combat.Move) bool {
    return move == fight_form_cyborg_saber.rises or move == fight_form_cyborg_saber.falls or
        move == fight_form_cyborg_saber.hammers or move == fight_form_cyborg_saber.rolls or
        move == fight_form_cyborg_saber.splits or move == fight_form_cyborg_saber.hews or
        move == fight_form_cyborg_saber.turns;
}

// at his back the turn has one bite, it lets go
fn whole_bite(mark: *const Mark) bool {
    return mark.move == fight_form_cyborg_saber.turns;
}

// one great star at a time: an older one thins out as the next goes off
fn novas_since(fist: SaberFist, mark: *const Mark) usize {
    var n: usize = 0;
    for (&fist.saber.marks) |*other| {
        if (!other.live or other.tick <= mark.tick or !has_nova(other.move)) continue;
        const lets_go = other.kind == .last or other.kind == .ball or whole_bite(other) or
            (other.kind == .boot and other.mob != null);
        n += @intFromBool(lets_go and other.kind != .rip and rank(fist, other) == 0);
    }
    return n;
}

// what a heavy lets go with: its points stand up all round the foe, then they fly
fn nova(fist: SaberFist, mark: *const Mark, age: usize, scratch: *Scratch) void {
    const at = SaberFist.own(mark.dir, mark.at[0], .{ mark.at[0], mark.at[1] });
    const side = mark.dir == .right or mark.dir == .left;
    const newer = novas_since(fist, mark);
    if (newer > @intFromBool(side)) return;
    // nailed from above, or torn upward
    const upright = mark.move == fight_form_cyborg_saber.falls or
        mark.move == fight_form_cyborg_saber.rises;
    const goes_round = mark.move == fight_form_cyborg_saber.turns;
    const opens = mark.move == fight_form_cyborg_saber.splits;
    // upright beside their own wide light there is no room for the largest
    const wide: f64 = if (side) 31 else 20;
    // the hammer has the gash of its slam beside the star
    const slams = mark.move == fight_form_cyborg_saber.hammers;
    const widest: f64 = if (slams and !side) 30 else 38;
    const most = if (goes_round or opens) wide else widest;
    const peak: f64 = if (mark.full) most else @min(most, 27);
    const floor: f64 = @as(f64, mark.ground) + @as(f64, if (side) -1 else 12);
    scratch.begin(.{ at[0] - 80, at[1] - 80 }, .{ 160, 160 });
    const aim: f64 = if (upright) -90 else aim_of(mark);
    splinters.nova(scratch, at, mark.level, age, peak, aim, floor, newer > 0 or !side);
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const under: SaberFist.Under = .{ .to = pen, .body = fist.body };
    scratch.lay(under, splinters.edges[mark.level], floor);
    // the rise's stands beside the lifted one, its blade and its moon
    const rises = mark.move == fight_form_cyborg_saber.rises;
    const beside: usize = if (rises and side) 400 else nova_most;
    const room = if (slams) 350 else beside;
    fist.pay_light(key_of(mark) - 2 * SaberFist.over, room, splinters.edges[mark.level]);
}

fn bite(fist: SaberFist, mark: *const Mark, age: usize, scratch: *Scratch) void {
    // the turn's last bite has its star already
    if (mark.kind == .rip and mark.move == fight_form_cyborg_saber.turns) return;
    const lets_go = (mark.kind != .bite and mark.kind != .spear) or whole_bite(mark);
    const nth = rank(fist, mark);
    const saws = mark.move == fight_form_cyborg_saber.rolls and !lets_go;
    // white at each tooth of the saw it would flicker: at the first one only
    if (mark.mob) |mob| if (!saws or mark.nth == 0) prints(fist, mob, age, lets_go);
    if (saws) return if (fist.saber.wheel.ground_from == null) saw_ring.spray(fist, mark, age);
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const at = [2]f64{ mark.at[0], mark.at[1] };
    const own = SaberFist.own(mark.dir, mark.at[0], at);
    // in a crowd the nearest one's star is whole, the next one gets a small one
    const whole = lets_go and nth == 0;
    const flies = whole and has_nova(mark.move) and mark.kind != .rip;
    if (flies) nova(fist, mark, age, scratch);
    const lives: usize = if (whole) impact.last_life else impact.small_life;
    const small: usize = if (lets_go and !has_nova(mark.move)) small_stars else 0;
    if (!flies and age < lives and nth <= small) {
        impact.star(SaberFist.Under{ .to = pen, .body = fist.body }, own, .{
            .level = mark.level,
            .age = age,
            .nth = @min(4, mark.nth),
            .last = whole,
            .thrust = mark.kind == .rip,
            .spare = true,
            .aim = aim_of(mark),
            .seed = mark.seed,
            .floor = mark.ground + @as(f64, switch (mark.dir) {
                .right, .left => -1,
                .down, .up => 12,
            }),
        });
        // it stands out from behind the foe
        // a rip's comes with the nova of its last bite
        const least = nth > 0 or mark.kind == .rip;
        const key = key_of(mark) - 2 * SaberFist.over;
        const edge = impact.ramps[mark.level][3];
        if (least) fist.pay(key, star_most / 2) else fist.pay_light(key, star_most, edge);
    }
    if (!lets_go or nth > 0 or age > 24) return;
    impact.scatter(pen.in_light(&.{}), own, age, mark.seed, .{
        .n = 2 + @as(usize, mark.level),
        .aim = -55,
        .speed = 3.4,
        .rest = 4,
        .ground = mark.ground,
    });
    fist.pay(key_of(mark) + 2 * SaberFist.over, bits_most);
}

const small_stars: usize = 1;

// how many the same bite struck before this one, nearer to him
pub fn rank(fist: SaberFist, mark: *const Mark) usize {
    var n: usize = 0;
    for (&fist.saber.marks) |*other| {
        if (!other.live or other.tick != mark.tick or other.kind != mark.kind) continue;
        n += @intFromBool(nearer(fist.saber, other, mark));
    }
    return n;
}

// the ring's order: the older of two
fn nearer(saber: *const Saber, a: *const Mark, b: *const Mark) bool {
    const n = saber.marks.len;
    const first = &saber.marks[0];
    const from: usize = saber.next_mark;
    const at_a = (@as(usize, a - first) + n - from) % n;
    const at_b = (@as(usize, b - first) + n - from) % n;
    return at_a < at_b;
}

// the foe in two hard tones for a frame, turned about for a second one as the blade lets go
fn prints(fist: SaberFist, mob: u8, age: usize, lets_go: bool) void {
    const game = fist.game;
    if (age > @intFromBool(lets_go) or mob >= game.mobs.n or !game.mobs.alive(mob)) return;
    var sprite = view_mob.sprite(game, mob);
    sprite.y -= @round(fist.saber.height(mob, game.tick));
    const tones: [2]palette.Color = if (age == 0) .{ .snow, .ink } else .{ .ink, .snow };
    const key = game.mobs.feet(mob)[1];
    const at = @as(f32, @floatFromInt(@divFloor(key, fixed_one))) + SaberFist.mob_key;
    for ([5][2]f32{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 }, .{ 0, 0 } }, 0..) |off, k| {
        if (fist.purse.left == 0) return;
        var one = sprite;
        one.x += off[0];
        one.y += off[1];
        var size: layout.Size = @bitCast(one.size);
        size.tint = @intCast(@backingInt(tones[@intFromBool(k == 4)]));
        size.unlit = true;
        one.size = @bitCast(size);
        fist.purse.sorted.add_keyed(one, at + SaberFist.over);
        fist.purse.left -= 1;
    }
}

const fixed_one = @import("engine:fixed.zig").one;

// a slot from the side, before and behind him the same gash lies along his way
fn soil(fist: SaberFist, mark: *const Mark, age: usize) void {
    if (age >= impact.slot_life) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const lit = pen.in_light(&.{});
    const at = [2]f64{ mark.at[0], mark.ground };
    const level: usize = mark.level;
    switch (mark.dir) {
        .right, .left => impact.slot(lit, pen, .{ at[0] + 3, at[1] }, level, age, mark.seed),
        .down, .up => gash(lit, pen, at, level, age, mark),
    }
    // on the grass, under all that stands
    fist.pay(mark.ground - 20, 90);
    cyborg_ink.clods(lit, .{ at[0], at[1] - 1 }, age, mark.seed, .{
        .ground = at[1],
        .n = 3 + level * 2,
        .up = 2.2 + @as(f64, @floatFromInt(level)) * 0.5,
        .lean = if (mark.dir == .right or mark.dir == .left) 0.8 else 0,
        .grass = true,
    });
    fist.pay(key_of(mark) + SaberFist.over, bits_most);
}

fn gash(lit: anytype, glow: anytype, at: [2]f64, level: usize, age: usize, mark: *const Mark) void {
    const ramp = impact.ramps[level];
    const long = 9 + 2 * level;
    const shut = (age -| impact.slot_life / 2) * long / impact.slot_life;
    const away: f64 = if (mark.dir == .down) -1 else 1;
    for (shut..long -| shut) |cell| {
        const along: f64 = @floatFromInt(cell);
        const y = at[1] + away * along;
        const inner = cell > shut + 1 and cell + shut + 2 < long;
        const bent: f64 = if (cell * 2 > long) 1 else 0;
        for ([_]f64{ 0, 1 }) |side| {
            const x = at[0] + side + bent;
            if (inner and age < 9) glow.put(x, y, ramp[if (age < 4) 1 else 2]) else {
                lit.put(x, y, if (inner and side == 1) .wine else .ink);
            }
        }
        const lump = cyborg_ink.noise(cell + mark.seed, 7);
        if (lump > 0.55) lit.put(at[0] - 1 + bent, y, .rust);
        if (lump < 0.4) lit.put(at[0] + 2 + bent, y, .rust);
    }
}

fn crown(fist: SaberFist, mark: *const Mark, age: usize, scratch: *Scratch) void {
    const great = mark.nth > 0 or mark.kind == .burst;
    const root = [2]f64{ mark.at[0] + 1, mark.at[1] };
    const floor = mark.ground;
    scratch.begin(.{ root[0] - 80, root[1] - 80 }, .{ 160, 120 });
    if (mark.kind == .crown) {
        if (@as(f32, @floatFromInt(fist.game.tick - mark.tick)) >= mark.size) return;
        splinters.crown(scratch, root, mark.level, great, age, floor);
    } else splinters.burst(scratch, root, mark.level, great, age, floor);
    scratch.lay(fist.pen_of(mark.dir, mark.at[0]), splinters.edges[mark.level], floor);
    fist.pay(key_of(mark) + 3 * SaberFist.over, crown_most);
}

const spear_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig").spear;

// on their way from foe to foe, and stuck in the one the crown grows in
fn spears(fist: SaberFist, scratch: *Scratch) void {
    const own = &fist.saber.splinters;
    for (&own.spears) |*spear| {
        if (!spear.live or spear.crown or !fist.game.mobs.alive(spear.mob)) continue;
        if (spear.left > spear_ticks) continue;
        const goal = fist.game.mobs.feet(spear.mob);
        const share = 1 - @as(f64, @floatFromInt(spear.left)) / spear_ticks;
        const to = [2]f64{
            @floatFromInt(@divFloor(goal[0], fixed_one)),
            @floatFromInt(@divFloor(goal[1], fixed_one)),
        };
        const from = [2]f64{ spear.from[0], spear.from[1] };
        const at = cyborg_ink.mix(from, to, share);
        const deg = std.math.radiansToDegrees(
            @import("engine:trig.zig").atan2(to[1] - from[1], to[0] - from[0]),
        );
        const tail = cyborg_ink.polar(.{ at[0], at[1] - 8 }, deg, -10);
        scratch.begin(.{ at[0] - 40, at[1] - 48 }, .{ 80, 80 });
        const ramp = splinters.ramps[own.level];
        splinters.splinter(scratch, ramp, tail, deg, 17, 4, at[1] + 30);
        scratch.lay(fist.purse.layer.pen(), splinters.edges[own.level], at[1] + 30);
        fist.pay(at[1] + SaberFist.mob_key, bits_most);
    }
}

/// a last bite and what it sets off: the grass under it is lit by day too
pub fn is_great(mark: *const Mark) bool {
    return switch (mark.kind) {
        .last, .rip, .burst, .crown, .ball, .boot, .thrown_off, .ring, .lands => true,
        .bite, .spear, .soil, .pin, .torn, .freed, .leaps, .slides, .heels, .rut => false,
    };
}

/// px a bite lights round it
pub fn flash(mark: *const Mark, age: usize) f32 {
    const wide: f32 = switch (mark.kind) {
        .bite, .spear => 22,
        .last,
        .rip,
        .burst,
        .crown,
        .ball,
        .boot,
        .thrown_off,
        => 40 + 6 * @as(f32, @floatFromInt(mark.level)),
        .ring => 60,
        .lands => 34 + 8 * @as(f32, @floatFromInt(mark.level)),
        .soil, .pin, .torn, .freed, .leaps, .slides, .heels, .rut => return 0,
    };
    const lives: f32 = if (wide < 30) 3 else 8;
    return wide * @max(0, 1 - @as(f32, @floatFromInt(age)) / lives);
}
