//! what the saber's cuts and his own feet leave on the grass: dust, seams, a foe pressed into it

const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const arm_band = @import("../../../../art/form/cyborg/arm_band.zig");
const Saber = @import("../../../../system/weapon/Saber.zig");
const combat = @import("../../../../fight/combat.zig");
const fight_form_cyborg_saber = @import("../../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../../art/form/cyborg/saber/bite_ticks.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const turf = @import("../../../../art/form/cyborg/saber/turf.zig");
const impact = @import("../../../../art/form/cyborg/saber/impact.zig");
const splinters = @import("../../../../art/form/cyborg/saber/splinters.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const view_mob = @import("../../../mob.zig");
const SaberFist = @import("Fist.zig");
const bitten = @import("bitten.zig");

const Mark = Saber.Mark;
const dust_most = 70;
const seam_most = 40;
// under all that stands
const flat_key = -20;

pub fn under(fist: SaberFist, mark: *const Mark, age: usize) void {
    const at = [2]f64{ mark.at[0], mark.ground };
    const level: f64 = @floatFromInt(mark.level);
    switch (mark.kind) {
        .last => pressed(fist, mark, age),
        .leaps => {
            seam(fist, mark, age, -12, 24);
            dust(fist, mark, age, SaberFist.along(mark.dir, at, -4, 0), 0.9);
        },
        .lands => {
            dust(fist, mark, age, at, 0.8 + 0.25 * level);
            clods(fist, mark, age, at, 4 + 2 * @as(usize, mark.level));
        },
        .slides => dust(fist, mark, age, SaberFist.along(mark.dir, at, -3, 0), 0.7),
        .soil => if (cleaving(mark.move)) {
            const long = 14 + 6 * level;
            // before and behind him the gash lies there already
            if (mark.dir == .right or mark.dir == .left) seam(fist, mark, age, 4 - long, long);
            dust(fist, mark, age, at, 1 + 0.2 * level);
        } else if (mark.move == fight_form_cyborg_saber.splits) opens(fist, mark, age, at),
        .torn => dust(fist, mark, age, at, 1),
        .boot => if (mark.mob == null) {
            dust(fist, mark, age, SaberFist.along(mark.dir, at, -18, 0), 0.8);
        },
        .thrown_off => dust(fist, mark, age, at, 0.9 + 0.2 * level),
        .heels => {
            const heel = SaberFist.along(mark.dir, at, -11, 0);
            seam(fist, mark, age, -14, 8);
            throws_back(fist, mark, age, heel, 2);
        },
        .rut => {
            seam(fist, mark, age, -9, 14);
            throws_back(fist, mark, age, SaberFist.along(mark.dir, at, -5, 0), 2);
        },
        .ball => {},
        .bite, .spear, .crown, .burst, .rip, .pin, .freed, .ring => {},
    }
}

fn cleaving(move: combat.Move) bool {
    return move == fight_form_cyborg_saber.cleaves or move == fight_form_cyborg_saber.hammers;
}

fn dust(fist: SaberFist, mark: *const Mark, age: usize, at: [2]f64, size: f64) void {
    if (age >= turf.dust_life) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    turf.dust(pen.in_light(&.{}), at, age, mark.seed, size);
    fist.pay(mark.ground + SaberFist.over, dust_most);
}

fn seam(fist: SaberFist, mark: *const Mark, age: usize, from: f64, long: f64) void {
    if (age >= turf.seam_life) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const at = SaberFist.along(mark.dir, .{ mark.at[0], mark.ground }, from, 0);
    const way = SaberFist.along(mark.dir, .{ 0, 0 }, 1, 0);
    turf.seam(pen.in_light(&.{}), pen, at, way, long, mark.level, age);
    fist.pay(mark.ground + flat_key, seam_most);
}

// what a heel or the wheel's rim tears out of the turf flies the other way
fn throws_back(fist: SaberFist, mark: *const Mark, age: usize, at: [2]f64, n: usize) void {
    if (age > 12) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const side = mark.dir == .right or mark.dir == .left;
    cyborg_ink.clods(pen.in_light(&.{}), .{ at[0], at[1] - 1 }, age, mark.seed, .{
        .ground = at[1],
        .n = n,
        .up = 3,
        .out = 0.8,
        .lean = if (side) -2.2 else 0,
        .grass = true,
        .rest = 5,
    });
    fist.pay(mark.ground + SaberFist.mob_key + SaberFist.over, 30);
}

// the chop out of the wheel: earth where it ends, the long one splits the ground before him
fn opens(fist: SaberFist, mark: *const Mark, age: usize, at: [2]f64) void {
    dust(fist, mark, age, at, 1 + 0.2 * @as(f64, @floatFromInt(mark.level)));
    if (!bite_ticks.bites_twice(mark.level, if (mark.full) bite_ticks.full_notch else 0)) return;
    // upright the gash is there already
    if (mark.dir == .right or mark.dir == .left) seam(fist, mark, age, -26, 40);
    teeth(fist, mark, age, SaberFist.along(mark.dir, at, -20, 0));
}

fn clods(fist: SaberFist, mark: *const Mark, age: usize, at: [2]f64, n: usize) void {
    if (age > 24) return;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    cyborg_ink.clods(pen.in_light(&.{}), .{ at[0], at[1] - 1 }, age, mark.seed, .{
        .ground = at[1],
        .n = n,
        .up = 3.8,
        .out = 2.4,
        .grass = true,
    });
    fist.pay(mark.ground + SaberFist.mob_key + SaberFist.over, 40);
}

const print_life = 12;
const shade_life = 7;

// the last bite stamps its shade into the grass: a star of it, at the last level all of its shape
fn pressed(fist: SaberFist, mark: *const Mark, age: usize) void {
    if (mark.level == 0 or age < 2 or age > print_life) return;
    const mob = mark.mob orelse return;
    const game = fist.game;
    // then it closes in, as the foe comes down
    if (mark.level == 2 and age <= shade_life) {
        if (mob >= game.mobs.n) return;
        var shade = view_mob.sprite(game, mob);
        const now = game.mobs.feet(mob);
        shade.x += mark.foot[0] - @as(f32, @floatFromInt(@divFloor(now[0], fixed_one)));
        shade.y += mark.foot[1] - @as(f32, @floatFromInt(@divFloor(now[1], fixed_one))) + 2;
        fist.tinted(shade, .navy, mark.foot[1] + flat_key, false);
        return;
    }
    // of a crowd only the nearest two are stamped
    if (bitten.rank(fist, mark) > 1) return;
    const out = @as(f64, @floatFromInt(age)) / print_life;
    const pen = fist.purse.layer.pen();
    impact.spikes(pen.in_light(&.{}), .{ mark.foot[0], mark.foot[1] }, .{
        .n = 11,
        .long = 17 * (1 - 0.5 * out * out),
        .aim = SaberFist.turned(mark.dir, 0),
        .wide = 2.4 * (1 - 0.6 * out),
        .flat = 0.42,
        .seed = mark.seed,
        .from = 0.18,
        .floor = mark.foot[1] + 20,
    }, .navy);
    fist.pay(mark.foot[1] + flat_key, 60);
}

const fixed_one = @import("engine:fixed.zig").one;

const teeth_from = 44;
const teeth_apart = 7;

/// the hammer's blow through the ground: a round of light, then its teeth
pub fn ring(fist: SaberFist, mark: *const Mark, age: usize) void {
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    const feet = [2]f64{ mark.at[0], mark.ground };
    const middle = SaberFist.along(mark.dir, feet, teeth_from, 0);
    const side = mark.dir == .right or mark.dir == .left;
    if (!side) {
        // from the front or behind a round is a bare ring: the turf it tears up says it
        dust(fist, mark, age, middle, 1.6);
        clods(fist, mark, age, middle, 6);
    } else if (age < 5) {
        turf.round(pen, middle, mark.level, age, mark.seed);
        fist.pay(mark.ground + flat_key, 120);
    }
    teeth(fist, mark, age, middle);
}

fn teeth(fist: SaberFist, mark: *const Mark, age: usize, middle: [2]f64) void {
    var scratch: Scratch = undefined;
    const pen = fist.pen_of(mark.dir, mark.at[0]);
    scratch.begin(.{ middle[0] - 80, middle[1] - 80 }, .{ 160, 160 });
    const all: usize = turf.teeth;
    for (0..all) |k| {
        const far = @as(f64, @floatFromInt(k * teeth_apart));
        const side = mark.dir == .right or mark.dir == .left;
        const staggered: f64 = if (k % 2 == 0) -5 else 5;
        const aside = if (side) 0 else staggered;
        const foot = SaberFist.along(mark.dir, middle, far, aside);
        const lean = if (side) 16 else aside * 2;
        turf.tooth(&scratch, foot, k, mark.level, age, lean);
    }
    scratch.lay(pen, splinters.edges[mark.level], middle[1] + 60);
    fist.pay(mark.ground + SaberFist.mob_key + 2 * SaberFist.over, 110);
}

/// beside him as he comes down on it
pub fn wake(fist: SaberFist) void {
    const player = &fist.game.player;
    if (player.mode != .attack or player.move != fight_form_cyborg_saber.falls) return;
    const from = bite_ticks.Fall.over;
    if (player.mode_ticks < from) return;
    const age = (player.mode_ticks - from) / SaberFist.frame_ticks;
    const high = fist.feet[1] - fist.saber.lift - 24;
    turf.wake(fist.pen(), fist.feet[0], high, age, fist.level);
    fist.pay(fist.feet_key - SaberFist.over, 90);
}

const ghosts_at = [2]f64{ 0.5, 0.95 };
const ghost_ticks = 6;
const ghost_most = 260;

/// where he just was as the lance carries him, two of him that thin out, and lines of the air
pub fn dash(fist: SaberFist) void {
    const saber = fist.saber;
    const px: f64 = @floatFromInt(saber.dashed);
    const since = fist.game.tick - saber.dash_tick;
    if (px < 8 or since > ghost_ticks) return;
    const way = fist.dir.ahead();
    for (ghosts_at, 0..) |share, k| {
        // the farther one is older
        const age = since / SaberFist.frame_ticks + k;
        if (age > 3) continue;
        const back: f32 = @floatCast(@round(px * share));
        var one = fist.body;
        one.x -= way[0] * back;
        one.y -= way[1] * back;
        const left = ([4]f64{ 0.5, 0.375, 0.25, 0.125 })[age];
        dithered(fist, one, ghost_tones[fist.level][k], left);
    }
    fist.pay(fist.feet_key - 0.1, ghost_most);
    if (since > 3) return;
    const ramp = impact.ramps[fist.level];
    const upright = fist.dir == .down or fist.dir == .up;
    // upright a line is a sprite a px
    const lines = [3]f64{ 0, 6, 12 };
    for (lines[@intFromBool(upright)..], 0..) |high, k| {
        const root = switch (fist.dir) {
            .right, .left => SaberFist.along(fist.dir, fist.feet, -8, -6 - high),
            .down, .up => blk: {
                const at = SaberFist.along(fist.dir, fist.feet, -8, high - 6);
                break :blk [2]f64{ at[0], at[1] - 10 };
            },
        };
        const long = px * ([3]f64{ 0.9, 0.7, 1 })[k] * @as(f64, if (upright) 0.6 else 1);
        const end = SaberFist.along(fist.dir, root, -long, 0);
        cyborg_ink.bar(fist.pen(), root, end, 1, 1, &.{ramp[1 + k % 2]});
    }
    fist.pay(fist.feet_key - 0.2, 80);
}

const ghost_tones = [3][2]palette.Color{
    .{ .sky, .navy }, .{ .pink, .wine }, .{ .lime, .navy },
};

fn dithered(fist: SaberFist, body: layout.Sprite, tone: palette.Color, share: f64) void {
    const pen = fist.purse.layer.pen();
    const left = @round(body.x);
    const top = @round(body.y);
    const box = arm_band.cell * layout.tile_px;
    for (0..box) |row| for (0..box) |column| {
        const x = left + @as(f64, @floatFromInt(column));
        const y = top + @as(f64, @floatFromInt(row));
        if (pen.kept(x, y, share) and SaberFist.inked(fist.px, body, x, y)) pen.put(x, y, tone);
    };
}
