//! the second gallows' dead one: a long dress, once white, brown from below, her hair over her face

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const ZombieShape = @import("../Shape.zig");
const pen = @import("pen.zig");
const man = @import("man.zig");
const HangedSeen = @import("Seen.zig");

const Color = palette.Color;

pub const heads = [2]pen.Head{
    pen.head(&.{
        "..nnnnn..", ".nnbnnnn.", "nnbnnnnnn", "nnnnnnnWn", "nnnnnnWWn",
        "nnnnnnkWk", "nnnnnnWWy", ".nnnnnWy.", "..nnnn...",
    }),
    pen.head(&.{
        "..nnnnn..", ".nnbnnnn.", "nnbnnnWWn", "nnnnWWWWn", "nnnnWkkWk",
        "nnnnWWWWy", "nnnnykkWy", ".nnnykky.", "..nnnky..",
    }),
};

// past her limbs: three folds and three ends of the hem, three locks and three ends of them
const folds_at = 0;
const hem_at = 3;
const locks_at = 6;
const ends_at = 9;

/// `dress`: its px without its line, her hair falls over them thinner
pub fn draw(out: *ZombieShape, seen: *const HangedSeen, dress: *ZombieShape) void {
    const trunk = seen.trunk();
    for ([_][2]HangedSeen.Limb{ .{ .knee_l, .foot_l }, .{ .knee_r, .foot_r } }) |leg| {
        var part: ZombieShape = undefined;
        part.clear();
        pen.line(&part, seen.of(leg[0]), seen.of(leg[1]), 1.8, &pen.colors("eu"));
        pen.lay(out, &part);
    }
    man.arm(out, seen, trunk, .{
        .side = seen.far(),
        .wide = 1.9,
        .sleeve = pen.colors("uw"),
        .hand = pen.colors("eu"),
        .off = 0,
    });
    dress.clear();
    bodice(dress, seen, trunk);
    skirt(dress, seen, trunk);
    var part: ZombieShape = undefined;
    part.clear();
    part.lay(dress);
    pen.lay(out, &part);
    man.arm(out, seen, trunk, .{
        .side = seen.near(),
        .wide = 2.2,
        .sleeve = pen.colors("su"),
        .hand = pen.colors("We"),
        .off = -1.6,
    });
}

fn bodice(dress: *ZombieShape, seen: *const HangedSeen, trunk: HangedSeen.Trunk) void {
    for (0..9) |i| {
        const share = @as(f64, @floatFromInt(i)) / 8;
        const at = pen.mixed(seen.neck(), seen.of(.hip), share);
        const waist: f64 = if (share > 0.75) 0.8 else 0;
        const wide = 3 + 0.4 * trig.sin(share * 3) - waist;
        var j: i32 = -6;
        while (j < 7) : (j += 1) {
            const across = @as(f64, @floatFromInt(j)) / 2;
            if (@abs(across) > wide) continue;
            const ahead = across * seen.faces;
            const lit: Color = if (ahead > -0.2) .snow else .sand;
            const px = HangedSeen.aside(at, trunk, across);
            dress.put_at(px[0], px[1], if (ahead < -1.6) .rust else lit);
        }
    }
}

// a sheet between three threads
fn skirt(dress: *ZombieShape, seen: *const HangedSeen, trunk: HangedSeen.Trunk) void {
    const rows = 26;
    for (0..rows + 1) |i| {
        const down = @as(f64, @floatFromInt(i)) / rows * 2;
        const over = down < 1;
        const share = if (over) down else down - 1;
        var row: [3][2]f64 = undefined;
        for (&row, 0..) |*own, nth| {
            const fold = seen.past(folds_at + nth);
            const from = if (over) seen.of(.hip) else fold;
            own.* = pen.mixed(from, if (over) fold else seen.past(hem_at + nth), share);
            const wide = 2.6 * (@as(f64, @floatFromInt(nth)) - 1);
            if (over) own.* = HangedSeen.aside(own.*, trunk, wide * (1 - share * 0.4));
        }
        for (0..2) |half| {
            const a = row[half];
            const b = row[half + 1];
            const count = @max(2, number.count_of(pen.far_of(a, b) * 2));
            for (0..count + 1) |j| {
                const along = @as(f64, @floatFromInt(j)) / @as(f64, @floatFromInt(count));
                const across = @as(f64, @floatFromInt(half)) + along;
                const color = cloth(seen, across, down) orelse continue;
                const at = pen.mixed(a, b, along);
                dress.put_at(at[0], at[1], color);
            }
        }
    }
}

// null: torn away there
fn cloth(seen: *const HangedSeen, across: f64, down: f64) ?Color {
    const tear = number.noise(@intFromFloat(@trunc(across * 4.5)), 7, 0) * 0.55;
    if (down > 2 - tear) return null;
    const holed = number.noise(@intFromFloat(@trunc(across * 5)), 12, 0) > 0.84;
    if (down > 1.35 and holed) return null;
    const waves = @as(f64, @floatFromInt(seen.frame)) * 0.05;
    const fold = trig.sin(across * 7 + waves + down);
    const lit = if (seen.faces > 0) across / 2 else 1 - across / 2;
    const dirt = down * 0.55 + number.soft_noise_at(across * 6, down * 7, 5) * 0.5;
    if (dirt > 1.36) return .navy;
    if (dirt > 1.2) return .wine;
    if (dirt > 1.04 or fold < -0.8 or lit < 0.12) return .rust;
    return if (fold < 0.1 or lit < 0.3 or dirt > 0.86) .sand else .snow;
}

/// behind her head, over her dress only here and there
pub fn hair_behind(
    out: *ZombieShape,
    seen: *const HangedSeen,
    head: [2]f64,
    dress: *const ZombieShape,
) void {
    var locks: ZombieShape = undefined;
    locks.clear();
    const tones = pen.colors("nk");
    const root = [2]f64{ head[0] - seen.faces * 2, head[1] - 1 };
    for ([_]usize{ 0, 2 }) |nth| {
        const lock = seen.past(locks_at + nth);
        pen.line(&locks, root, lock, 1.6, &tones);
        pen.line(&locks, lock, seen.past(ends_at + nth), 1.3, &tones);
    }
    var part: ZombieShape = undefined;
    part.clear();
    var each = locks.drawn();
    while (each.next()) |px| {
        const on_dress = dress.at(px.x, px.y) != .clear;
        if (on_dress and number.noise(px.x, px.y, 4) <= 0.8) continue;
        part.put(px.x, px.y, px.color);
    }
    pen.lay(out, &part);
}

/// a lock before her face, it parts as she wakes
pub fn hair_before(out: *ZombieShape, seen: *const HangedSeen, head: [2]f64) void {
    const aside = seen.faces * (2.4 * (1 - seen.awake) + 3 * seen.awake);
    const falls = [2]f64{ head[0] + aside, head[1] + 3 };
    const root = [2]f64{ head[0] + seen.faces * 1.5, head[1] - 2 };
    pen.line(out, root, falls, 1.4, &pen.colors("nk"));
    pen.line(out, falls, seen.past(locks_at + 1), 1.2, &pen.colors("nn"));
}

test "woman: her cloth is torn and brown from below, whole and white at the waist" {
    const t = std.testing;
    const seen: HangedSeen = .{
        .at = &.{},
        .knots = 0,
        .faces = 1,
        .awake = 0,
        .leads = 0,
        .reaches = false,
        .frame = 0,
    };
    var torn: usize = 0;
    for (0..40) |i| {
        const across = @as(f64, @floatFromInt(i)) / 20;
        try t.expect(cloth(&seen, across, 0) != null);
        torn += @intFromBool(cloth(&seen, across, 1.95) == null);
    }
    try t.expect(torn > 10);
}
