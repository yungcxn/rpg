//! the player's health in hp: hits, death, healing, a heart's look; the stamina and mana bars

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const art_hud = @import("../art/hud.zig");
const combat = @import("../fight/combat.zig");
const hp = @import("../fight/hp.zig");
const Skilltree = @import("../Skilltree.zig");

// stamina and mana share the vessel: their max, raised by vessel pieces (Skilltree)

/// stamina and mana points and form time ticks in parts: every rate a tick a whole number
pub const part = 240;

/// a comptime amount of points or ticks in parts; one off the part grid fails to compile
pub fn parts(comptime amount: comptime_float) comptime_int {
    const exact = amount * part;
    if (@round(exact) != exact) @compileError("off the part grid");
    return @intFromFloat(exact);
}

/// whole stamina or mana points in parts
pub fn in_parts(points: u16) u32 {
    return @as(u32, points) * part;
}

pub const hurt_ticks = 60;
pub const form_max = parts(40 * 60);
pub const form_min = form_max / 4;
pub const stamina_rest_ticks = 40;
const stamina_regen = parts(0.3);
const mana_refill_ticks = combat.mana_refill_s * layout.ticks_per_second;
const mana_per_tick = @divExact(Skilltree.start_vessel * part, mana_refill_ticks);

pub const Vitals = struct {
    health: u16 = Skilltree.start_health,
    hurt_cool: u16 = 0,
    stamina: u32 = in_parts(Skilltree.start_vessel),
    stamina_rest: u8 = 0,
    mana: u32 = in_parts(Skilltree.start_vessel),
    form_time: u32 = form_max,
    wetness: u16 = 0,
    winded: u8 = 0,

    pub fn spend(self: *Vitals, points: u16) void {
        self.stamina -|= in_parts(points);
        self.stamina_rest = stamina_rest_ticks;
    }

    /// stamina comes back after its rest, never while the player attacks or rolls
    pub fn regen_stamina(self: *Vitals, busy: bool, vessel: u16) void {
        if (busy) return;
        if (self.stamina_rest > 0) {
            self.stamina_rest -= 1;
            return;
        }
        self.stamina = @min(in_parts(vessel), self.stamina + stamina_regen);
    }

    pub fn regen_mana(self: *Vitals, vessel: u16) void {
        self.mana = @min(in_parts(vessel), self.mana + mana_per_tick);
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
    const held = @min(hp.heart, health -| @as(u16, @intCast(i * hp.heart)));
    if (held == hp.heart) return .full;
    if (held > hp.half_heart) return .full_cracked;
    if (held == hp.half_heart) return .half;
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

/// the bar's fill px for `points_parts` of `vessel`, rounded to the nearest
pub fn bar_fill(points_parts: u32, vessel: u16) u8 {
    const full = in_parts(vessel);
    const share = @as(f32, @floatFromInt(@min(points_parts, full))) / @as(f32, @floatFromInt(full));
    return @intFromFloat(@round(share * @as(f32, @floatFromInt(bar_fill_total(vessel)))));
}

test "a fight_hp.heart's halves: full at 10 hp, cracked under that, empty at none" {
    const t = std.testing;
    try t.expectEqual(.full, look(3 * hp.heart, 2));
    try t.expectEqual(.empty, look(3 * hp.heart, 3));
    try t.expectEqual(.half, look(hp.heart + hp.half_heart, 1));
    try t.expectEqual(.cracked, look(hp.heart + 1, 1));
    try t.expectEqual(.cracked, look(hp.heart + hp.half_heart - 1, 1));
    try t.expectEqual(.full_cracked, look(hp.heart + hp.half_heart + 1, 1));
    try t.expectEqual(.full_cracked, look(2 * hp.heart - 1, 1));
    try t.expectEqual(.empty, look(hp.heart, 1));
    try t.expectEqual(.empty, look(0, 0));
    try t.expectEqual(.full, look(std.math.maxInt(u16), 7));
}
