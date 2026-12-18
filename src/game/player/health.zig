//! the player's health in hp: hits, death, healing, a heart's look; the stamina and mana bars

const std = @import("std");
const engine_shader_layout = @import("engine:shader/layout.zig");
const art_hud = @import("../art/hud.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_hp = @import("../fight/hp.zig");
const Skilltree = @import("../Skilltree.zig");

// stamina and mana share the vessel: their max, raised by vessel pieces (Skilltree)

pub const hurt_ticks = 60;
pub const form_max = 40.0 * 60.0;
pub const form_min = form_max / 4.0;
pub const wet_ground = 0.3;
pub const stamina_rest_ticks = 40;
const stamina_regen = 0.3;
const mana_refill_ticks: f32 = fight_combat.mana_refill_s * engine_shader_layout.ticks_per_second;
const mana_per_tick = Skilltree.start_vessel / mana_refill_ticks;

pub const Vitals = struct {
    health: u16 = Skilltree.start_health,
    hurt_cool: u16 = 0,
    stamina: f32 = Skilltree.start_vessel,
    // FIXME perf: stamina_rest holds at most 40 and winded (u16) at most 180
    //   fix: u8 for both (Vitals 28 -> 24 B; the dump layout stamp changes)
    //   gain: rule only (smallest int)
    stamina_rest: u32 = 0,
    mana: f32 = Skilltree.start_vessel,
    form_time: f32 = form_max,
    wetness: f32 = 0,
    winded: u16 = 0,

    pub fn spend(self: *Vitals, cost: f32) void {
        self.stamina = @max(0, self.stamina - cost);
        self.stamina_rest = stamina_rest_ticks;
    }

    /// stamina comes back after its rest, never while the player attacks or rolls
    pub fn regen_stamina(self: *Vitals, busy: bool, vessel: u16) void {
        if (busy) return;
        if (self.stamina_rest > 0) {
            self.stamina_rest -= 1;
            return;
        }
        const full: f32 = @floatFromInt(vessel);
        self.stamina = @min(full, self.stamina + stamina_regen);
    }

    pub fn regen_mana(self: *Vitals, vessel: u16) void {
        const full: f32 = @floatFromInt(vessel);
        self.mana = @min(full, self.mana + mana_per_tick);
    }
};

// proofs/Proofs/Health.lean models it
pub const Hit = struct { left: u16, died: bool };

pub fn hit(health: u16, damage: u16) Hit {
    const left = health -| damage;
    return .{ .left = left, .died = left == 0 };
}

pub fn heal(health: u16, amount: u16, full: u16) u16 {
    return @min(full, health +| amount);
}

/// how heart `i` looks at `health`: each half full at 10 hp, cracked under that, else empty
pub const Look = enum { empty, cracked, half, full_cracked, full };

pub fn look(health: u16, i: usize) Look {
    const held = @min(fight_hp.heart, health -| @as(u16, @intCast(i * fight_hp.heart)));
    if (held == fight_hp.heart) return .full;
    if (held > fight_hp.half_heart) return .full_cracked;
    if (held == fight_hp.half_heart) return .half;
    return if (held > 0) .cracked else .empty;
}

// the stamina and mana bars: a middle tile per 10 points of the vessel (the hud draws them)
const points_per_middle = 10;

pub fn bar_middles(vessel: u16) u8 {
    return @intCast(vessel / points_per_middle);
}

pub fn bar_fill_total(vessel: u16) u8 {
    const middles = bar_middles(vessel);
    const fill = art_hud.stamina.fill_px;
    return fill[0] + fill[2] + middles * fill[1];
}

pub fn bar_fill(points: f32, vessel: u16) u8 {
    const share = std.math.clamp(points / @as(f32, @floatFromInt(vessel)), 0, 1);
    return @intFromFloat(@round(share * @as(f32, @floatFromInt(bar_fill_total(vessel)))));
}

test "a fight_hp.heart's halves: full at 10 hp, cracked under that, empty at none" {
    const t = std.testing;
    try t.expectEqual(.full, look(3 * fight_hp.heart, 2));
    try t.expectEqual(.empty, look(3 * fight_hp.heart, 3));
    try t.expectEqual(.half, look(fight_hp.heart + fight_hp.half_heart, 1));
    try t.expectEqual(.cracked, look(fight_hp.heart + 1, 1));
    try t.expectEqual(.cracked, look(fight_hp.heart + fight_hp.half_heart - 1, 1));
    try t.expectEqual(.full_cracked, look(fight_hp.heart + fight_hp.half_heart + 1, 1));
    try t.expectEqual(.full_cracked, look(2 * fight_hp.heart - 1, 1));
    try t.expectEqual(.empty, look(fight_hp.heart, 1));
    try t.expectEqual(.empty, look(0, 0));
    try t.expectEqual(.full, look(std.math.maxInt(u16), 7));
}
