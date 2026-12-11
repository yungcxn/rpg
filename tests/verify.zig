//! invariants that must hold after every simulation tick, shared by all headless runs

const std = @import("std");
const sim = @import("sim");
const engine = @import("engine");

pub const Error = error{
    FeetInSolid,
    OffMap,
    NotFinite,
    OutOfRange,
    BadBag,
    TooManySounds,
};

pub fn all(g: *const sim.Game) Error!void {
    try finite(g);
    try on_map(g);
    try feet_clear(g);
    try stats(g);
    try bag(g);
    try mobs(g);
    try sounds(g);
    try lights(g);
}

pub fn finite(g: *const sim.Game) Error!void {
    try finite_xy(g.player.pos);
    try finite_xy(sim.scene.focus(g, .{}));
    for (g.carry.drops.items) |d| try finite_xy(d.pos);
}

fn finite_xy(v: [2]f32) Error!void {
    if (!std.math.isFinite(v[0]) or !std.math.isFinite(v[1])) return error.NotFinite;
}

fn map_px() [2]f32 {
    return .{ sim.overworld.w * engine.frame.tile_px, sim.overworld.h * engine.frame.tile_px };
}

pub fn on_map(g: *const sim.Game) Error!void {
    if (!inside(g.player.feet())) return error.OffMap;
}

fn inside(r: [4]f32) bool {
    const m = map_px();
    return r[0] >= 0 and r[1] >= 0 and r[0] + r[2] <= m[0] and r[1] + r[3] <= m[1];
}

pub fn feet_clear(g: *const sim.Game) Error!void {
    if (g.player.ledge_hop != null) return;
    if (sim.overworld.first_solid_in(&g.solid, g.player.feet())) |t| {
        std.log.err("tick {d}: feet {any} overlap solid tile {d},{d}", .{
            g.tick, g.player.feet(), t[0], t[1],
        });
        return error.FeetInSolid;
    }
}

pub fn stats(g: *const sim.Game) Error!void {
    const ok = g.vitals.health <= g.tree.max_health and
        in(g.vitals.stamina, @floatFromInt(g.tree.stamina_max)) and
        in(g.vitals.mana, sim.combat.max_mana) and
        in(g.vitals.wolf_time, sim.Game.wolf_max);
    if (!ok) {
        std.log.err("tick {d}: hp {d} stamina {d} mana {d} wolf {d}", .{
            g.tick, g.vitals.health, g.vitals.stamina, g.vitals.mana, g.vitals.wolf_time,
        });
        return error.OutOfRange;
    }
}

fn in(v: f32, max: f32) bool {
    return std.math.isFinite(v) and v >= 0 and v <= max;
}

pub fn bag(g: *const sim.Game) Error!void {
    try bag_of(&g.inventory);
}

fn bag_of(inv: *const sim.Inventory) Error!void {
    if (inv.len > sim.Inventory.bag_slots) return error.BadBag;
    for (inv.count, 0..) |c, i| {
        const used = i < inv.len;
        if (used and (c == 0 or c > sim.items.info.get(inv.item[i]).stack)) return error.BadBag;
        if (!used and c != 0) return error.BadBag;
    }
    for (inv.left, 0..) |slot, k| if (slot) |it| {
        if (!inv.has(it)) return error.BadBag;
        if (std.mem.indexOfScalar(?sim.items.Item, inv.left[k + 1 ..], it) != null)
            return error.BadBag;
    };
}

pub fn mobs(g: *const sim.Game) Error!void {
    const r = &g.mobs;
    for (0..r.n) |i| {
        const whole = r.row(i).poise;
        try finite_xy(r.pos[i]);
        try finite_xy(r.face[i]);
        const guarded = @intFromBool(r.row(i).guard != null);
        if (r.pick[i] >= r.row(i).attacks.len + guarded) return error.OutOfRange;
        if (!inside(r.body_of(i))) return error.OffMap;
        if (r.hp[i] > r.row(i).hp) return error.OutOfRange;
        if (r.poise[i] == 0 or r.poise[i] > whole) return error.OutOfRange;
        if ((r.poise[i] < whole) != (r.poise_rest[i] > 0)) return error.OutOfRange;
        if (sim.overworld.first_solid_in(&g.solid, r.base_of(i)) != null) return error.FeetInSolid;
    }
}

pub fn lights(g: *const sim.Game) Error!void {
    var buf: [engine.frame.max_lights]engine.frame.Light = undefined;
    const view = [2]f32{ 320, 180 };
    const f = sim.scene.focus(g, .{});
    const cam = [2]f32{ f[0] - view[0] / 2, f[1] - view[1] / 2 };
    for (sim.scene.lights(&buf, g, .{}, cam, view)) |l| {
        const ok = std.math.isFinite(l.x) and std.math.isFinite(l.y) and
            std.math.isFinite(l.height) and std.math.isFinite(l.radius) and l.radius > 0;
        if (!ok) return error.NotFinite;
    }
}

pub fn sounds(g: *const sim.Game) Error!void {
    if (g.sounds.count() > engine.Mixer.voices) return error.TooManySounds;
}

test "a fresh game holds every invariant" {
    var g = sim.Game.init(&sim.overworld.baked);
    try all(&g);
    try std.testing.expect(!in(-1, 1) and !in(2, 1) and !in(std.math.nan(f32), 1));
}

test "a mob pushed into a wall is caught" {
    var g = sim.Game.init(&sim.overworld.baked);
    try std.testing.expect(g.mobs.n > 0);
    var wall: usize = 0;
    for (g.solid, 0..) |solid, i| {
        const x = i % sim.overworld.w;
        const y = i / sim.overworld.w;
        if (solid and x > 2 and y > 2 and x + 3 < sim.overworld.w and y + 3 < sim.overworld.h) {
            wall = i;
            break;
        }
    }
    const tile: f32 = engine.frame.tile_px;
    const at = [2]f32{
        @as(f32, @floatFromInt(wall % sim.overworld.w)) * tile,
        @as(f32, @floatFromInt(wall / sim.overworld.w)) * tile,
    };
    const b = g.mobs.base_of(0);
    g.mobs.pos[0] = .{ at[0] - (b[0] - g.mobs.pos[0][0]), at[1] - (b[1] - g.mobs.pos[0][1]) };
    try std.testing.expectError(error.FeetInSolid, mobs(&g));
}

// FIXME: this and the flat_rect test below check items.zig and ui/text/fit.zig, not the invariants
// this file holds: each beside the code it tests (items.zig already tests add and take)
test "bag ops: add all or nothing, take one, stacks whole, a quickslot only while owned" {
    const items = sim.items;
    const consumables = [_]items.Item{ .apple, .soda, .scare_em, .slowheal, .ragebait };
    for (0..8) |seed| {
        var rng: std.Random.DefaultPrng = .init(seed);
        const random = rng.random();
        var inv: sim.Inventory = .{};
        for (0..4000) |_| {
            const item = consumables[random.uintLessThan(usize, consumables.len)];
            const before = inv.count_of(item);
            const stack = items.info.get(item).stack;
            if (random.uintLessThan(u8, 4) == 0) {
                inv.put_left_at(item, random.uintLessThan(u8, sim.Inventory.quickslots));
                try std.testing.expectEqual(before, inv.count_of(item));
            } else if (random.boolean()) {
                const amount = random.uintLessThan(u8, 2 * stack);
                var room: u16 = (sim.Inventory.bag_slots - @as(u16, inv.len)) * stack;
                for (inv.item[0..inv.len], inv.count[0..inv.len]) |it, n| {
                    if (it == item) room += stack - n;
                }
                const took = inv.add(item, amount);
                try std.testing.expectEqual(room >= amount, took);
                try std.testing.expectEqual(before + if (took) amount else 0, inv.count_of(item));
            } else {
                const took = inv.take(item);
                try std.testing.expectEqual(before > 0, took);
                try std.testing.expectEqual(before - @intFromBool(took), inv.count_of(item));
            }
            try bag_of(&inv);
        }
    }
}

test "flat_rect on the real plates: each card plate and the folio box sit inside their art" {
    const info = sim.cards.info_mod;
    const face_w = 3 * engine.frame.tile_px;
    const face_h = 4 * engine.frame.tile_px;
    for (std.enums.values(sim.cards.Card)) |card| {
        const plate = info.plates.get(card);
        try std.testing.expect(plate.w > 0 and plate.h > 0);
        try std.testing.expect(plate.x + plate.w <= face_w and plate.y + plate.h <= face_h);
    }
    const box = info.about_box;
    try std.testing.expect(box.w > 0 and box.h > 0);
    try std.testing.expect(box.x + box.w <= sim.art_menu_cards.folio_w);
    try std.testing.expect(box.y + box.h <= sim.art_menu_cards.folio_h);
}
