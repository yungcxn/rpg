//! the weapon balance model: each blade class's light chain against the balance rules

// damage, time, stamina and ground covered per class, held against kb/design/weapons.txt weapon
// balance
const std = @import("std");
const combat = @import("combat.zig");
const class = @import("class.zig");
const layout = @import("engine:shader/layout.zig");
const fight_weapon_hedgecutter = @import("weapon/hedgecutter.zig");

pub const Row = struct {
    weapon: combat.Weapon,
    // the light chains played whole and started again: hp, ticks and stamina a cycle
    chain_damage: f32 = 0,
    chain_ticks: f32 = 0,
    chain_stamina: f32 = 0,
    // the mean ground a chain hit sweeps, reach times sweep in px squared
    chain_area: f32 = 0,

    fn chain_dps(self: Row) f32 {
        return self.chain_damage / self.chain_ticks * layout.ticks_per_second;
    }

    fn stamina_per_hp(self: Row) f32 {
        return self.chain_stamina / self.chain_damage;
    }
};

fn float(x: anytype) f32 {
    return @floatFromInt(x);
}

pub fn row(comptime weapon: combat.Weapon) Row {
    const class_row = class.by_weapon.getPtrConst(weapon);
    var out: Row = .{ .weapon = weapon };
    const chains: []const combat.Move = if (weapon == .hedgecutter)
        &fight_weapon_hedgecutter.cycle
    else
        combat.lights[0..class_row.lights];
    for (chains, 1..) |move, count| {
        const spec = class_row.moves.get(move);
        const last = count % class_row.lights == 0;
        // a light goes on at its chain point; the finisher plays out whole
        out.chain_damage += float(cut_damage(weapon, move, spec.damage + class_row.mob_bonus));
        out.chain_ticks += if (last) float(spec.total()) else float(spec.chain_from);
        out.chain_stamina += float(spec.stamina);
        out.chain_area += spec.reach * spec.sweep / float(chains.len);
    }
    return out;
}

pub const rows = blk: {
    const blades = class.all_blades;
    var out: [blades.len]Row = undefined;
    for (blades, 0..) |w, i| out[i] = row(w);
    break :blk out;
};

// the band every class's chain damage per second keeps around the sword's (kb/design/weapons.txt)
pub const band = 0.15;

fn sword() Row {
    return rows[0];
}

fn in_band(class_row: Row) bool {
    return @abs(class_row.chain_dps() / sword().chain_dps() - 1) <= band;
}

// sorted by ground swept, stamina per hp never falls: a bigger reach costs more
fn pays_for_reach(class_row: Row) bool {
    for (rows) |other| {
        const smaller = other.chain_area < class_row.chain_area;
        if (smaller and other.stamina_per_hp() > class_row.stamina_per_hp()) return false;
    }
    return true;
}

// the classes still off the rules: retuning takes one out, nothing new comes in (a ratchet)
const off_band = [_]combat.Weapon{ .glowy, .dreck, .shears };
const off_reach = [_]combat.Weapon{ .bridgebreaker, .glowy, .moon };

fn off(comptime rule: fn (Row) bool) []const combat.Weapon {
    var out: []const combat.Weapon = &.{};
    for (rows) |class_row| {
        if (!rule(class_row)) out = out ++ .{class_row.weapon};
    }
    return out;
}

test "balance: the classes off the band and off the reach rule are the known ones" {
    try std.testing.expectEqualSlices(combat.Weapon, &off_band, comptime off(in_band));
    try std.testing.expectEqualSlices(combat.Weapon, &off_reach, comptime off(pays_for_reach));
}

// what a move lands on each thing in its reach: Shears' snips cut twice, the second weaker;
// the Hedgecutter's edge; Kittygun's every round
fn cut_damage(weapon: combat.Weapon, move: combat.Move, damage: u16) u16 {
    const fight_weapon_shears = @import("weapon/shears.zig");
    if (weapon == .shears and fight_weapon_shears.snips(move))
        return damage + fight_weapon_shears.second(damage);
    if (weapon == .hedgecutter) return fight_weapon_hedgecutter.cut(move, damage);
    const rounds = class.spec(weapon, move).niche.rounds;
    return if (weapon == .kittygun) damage * rounds else damage;
}
