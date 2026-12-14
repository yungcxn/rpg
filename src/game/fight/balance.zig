//! the weapon balance model: each blade class's light chain against the balance rules

// damage, time, stamina and ground covered per class, held against kb/design/weapons.txt weapon
// balance
const std = @import("std");
const combat = @import("combat.zig");
const engine = @import("engine");

pub const Row = struct {
    weapon: combat.Weapon,
    // the light chain played whole and started again: hp, ticks and stamina a cycle
    chain_damage: f32 = 0,
    chain_ticks: f32 = 0,
    chain_stamina: f32 = 0,
    // the mean ground a chain hit sweeps, reach times sweep in px squared
    chain_area: f32 = 0,

    pub fn chain_dps(r: Row) f32 {
        return r.chain_damage / r.chain_ticks * engine.layout.ticks_per_second;
    }

    pub fn stamina_per_hp(r: Row) f32 {
        return r.chain_stamina / r.chain_damage;
    }
};

fn f(x: anytype) f32 {
    return @floatFromInt(x);
}

pub fn row(comptime w: combat.Weapon) Row {
    const c = combat.classes.getPtrConst(w);
    var out: Row = .{ .weapon = w };
    for (combat.lights[0..c.lights], 0..) |m, k| {
        const s = c.moves.get(m);
        const last = k == c.lights - 1;
        // a light goes on at its chain point; the finisher plays out whole
        out.chain_damage += f(cut_damage(w, m, s.damage + c.mob_bonus));
        out.chain_ticks += if (last) f(s.total()) else f(s.chain_from);
        out.chain_stamina += s.stamina;
        out.chain_area += s.reach * s.sweep / f(c.lights);
    }
    return out;
}

pub const rows = blk: {
    const blades = combat.all_blades;
    var out: [blades.len]Row = undefined;
    for (blades, 0..) |w, i| out[i] = row(w);
    break :blk out;
};

// the band every class's chain damage per second keeps around the sword's (kb/design/weapons.txt)
pub const band = 0.15;

fn sword() Row {
    return rows[0];
}

pub fn in_band(r: Row) bool {
    return @abs(r.chain_dps() / sword().chain_dps() - 1) <= band;
}

// sorted by ground swept, stamina per hp never falls: a bigger reach costs more
pub fn pays_for_reach(r: Row) bool {
    for (rows) |o| {
        if (o.chain_area < r.chain_area and o.stamina_per_hp() > r.stamina_per_hp()) return false;
    }
    return true;
}

// the classes still off the rules: retuning takes one out, nothing new comes in (a ratchet)
const off_band = [_]combat.Weapon{ .glowy, .dreck, .shears };
const off_reach = [_]combat.Weapon{ .bridgebreaker, .glowy, .moon };

fn off(comptime rule: fn (Row) bool) []const combat.Weapon {
    var out: []const combat.Weapon = &.{};
    for (rows) |r| {
        if (!rule(r)) out = out ++ .{r.weapon};
    }
    return out;
}

test "balance: the classes off the band and off the reach rule are the known ones" {
    try std.testing.expectEqualSlices(combat.Weapon, &off_band, comptime off(in_band));
    try std.testing.expectEqualSlices(combat.Weapon, &off_reach, comptime off(pays_for_reach));
}

// what a move lands on each thing in its reach: Shears' snips cut twice, the second weaker
fn cut_damage(w: combat.Weapon, m: combat.Move, damage: u16) u16 {
    const shears = @import("weapons/shears.zig");
    return if (w == .shears and shears.snips(m)) damage + shears.second(damage) else damage;
}
