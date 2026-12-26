//! what of the cutlass lies flat under all that stands: light, shades, tears, the grave, what fell

const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const RowPen = @import("../RowPen.zig");
const view_mob = @import("../../../mob.zig");
const Glimpse = @import("Glimpse.zig");
const upright = @import("upright.zig");
const Litter = @import("../../../../system/weapon/Cutlass/Litter.zig");
const cloak = @import("../../../../art/form/pirate/pistol/cloak.zig");
const coin = @import("../../../../art/form/pirate/pistol/coin.zig");
const cut_spray = @import("../../../../art/form/pirate/pistol/cut_spray.zig");
const flip = @import("../../../../art/form/pirate/pistol/flip.zig");
const grave = @import("../../../../art/form/pirate/pistol/grave.zig");
const gust = @import("../../../../art/form/pirate/pistol/gust.zig");
const mark = @import("../../../../art/form/pirate/pistol/mark.zig");
const pistol_fire = @import("../../../../art/form/pirate/pistol/pistol_fire.zig");
const plates = @import("../../../../art/form/pirate/pistol/plates.zig");
const quarters = @import("../../../../art/form/pirate/pistol/quarters.zig");
const scar = @import("../../../../art/form/pirate/pistol/scar.zig");
const underfoot = @import("../../../../art/form/pirate/pistol/underfoot.zig");

const under_all = 10_000;

/// all of it nearer to him than ring `out`
pub fn add(seen: *const Glimpse, out: u8) void {
    const pen = seen.begin();
    const earth = seen.ground_seen.earth(pen);
    const shade = seen.ground_seen.shade(pen);
    const marks = &seen.cutlass.marks;
    var live: [marks_most]Live = undefined;
    var n: usize = 0;
    for (&marks.list, 0..) |*one, i| {
        const age = marks.age(i, seen.tick) orelse continue;
        if (!upright.stays(seen, one.at, out)) continue;
        live[n] = .{ .mark = one, .age = age };
        n += 1;
    }
    for (live[0..n]) |*one| shines(seen, pen, one.mark, one.age);
    his_light(seen, pen);
    // no part of a later one hides an earlier one's shade
    for (live[0..n]) |*one| torn(earth, one.mark, one.age);
    for (live[0..n]) |*one| shaded(shade, one.mark, one.age);
    his_shades(seen, shade);
    // no shade falls into a pit, its gold does
    for (live[0..n]) |*one| if (one.mark.what == .grave) dug(seen, pen, one.mark, one.age);
    for (live[0..n]) |*one| upright.thrown(earth, one.mark, .lying, one.age);
    const airs = &seen.cutlass.airs;
    for (&airs.list, 0..) |*air, i| {
        const age = airs.age(i, seen.tick) orelse continue;
        if (upright.stays(seen, air.at, out)) upright.shed(earth, air, .lying, age);
    }
    seen.put(seen.cam[1] - under_all);
}

const marks_most = @typeInfo(@FieldType(Litter, "list")).array.len;
const Live = struct { mark: *const Litter.Mark, age: u32 };

fn shines(seen: *const Glimpse, pen: RowPen, one: *const Litter.Mark, age: u32) void {
    const at = Glimpse.ground(one.at);
    const shone = seen.ground_seen.light(pen, at);
    switch (one.what) {
        .bark => pistol_fire.glow(shone, upright.bark_of(one), age),
        .bolt, .bite, .scar, .part, .spray, .split, .pay, .grave, .broken, .thrown => {},
        .plates, .dropped, .gold, .gust, .earth => {},
    }
}

// the skull's over his palm, that of an x its foe keeps
fn his_light(seen: *const Glimpse, pen: RowPen) void {
    if (seen.cutlass.flip) |*thrown| if (thrown.side == .skull) {
        const palm = upright.spot_of(thrown.palm);
        flip.glow(seen.ground_seen.light(pen, palm.at), palm, seen.since(thrown.known_at));
    };
    const mobs = &seen.game.mobs;
    for (seen.cutlass.brands.of[0..mobs.n], 0..) |*brand, i| {
        if (brand.kept_at > seen.tick) continue;
        const age = seen.since(brand.kept_at);
        if (age >= mark.kept_glow_life) continue;
        const foot = cull.feet(view_mob.sprite(seen.game, i));
        const at = [2]f64{ fixed.float_of(mobs.middle(i)[0]), foot };
        mark.kept_glow(seen.ground_seen.light(pen, at), at, age);
    }
}

fn torn(pen: anytype, one: *const Litter.Mark, age: u32) void {
    const at = Glimpse.ground(one.at);
    const look = Glimpse.way_of(one.look);
    switch (one.what) {
        .scar => {
            const tear = upright.tear_of(one);
            if (age < tear.life()) scar.draw(pen, &tear, age, one.seed);
        },
        .gust => for ([_]gust.What{ .dust, .grass }) |what|
            gust.draw(pen, at, look, what, age, one.seed),
        .bark, .bolt, .bite, .part, .spray, .split, .pay, .grave, .broken, .thrown => {},
        .plates, .dropped, .gold, .earth => {},
    }
}

fn dug(seen: *const Glimpse, pen: RowPen, one: *const Litter.Mark, age: u32) void {
    const at = Glimpse.ground(one.at);
    grave.pit(seen.ground_seen.earth(pen), at, age, one.seed);
    if (age < grave.throws_after) return;
    grave.glow(seen.ground_seen.light(pen, at), at, age - grave.throws_after);
}

fn shaded(pen: anytype, one: *const Litter.Mark, age: u32) void {
    const at = Glimpse.ground(one.at);
    const look = Glimpse.way_of(one.look);
    switch (one.what) {
        .pay => |count| coin.pay_shade(pen, at, one.up, count, look, age, one.seed),
        .spray => cut_spray.shade(pen, at, one.up, look, one.level, age, one.seed),
        .dropped => |how| coin.shade(pen, &upright.toss_of(one, how), age),
        .plates => plates.shade(pen, &upright.plates_of(one), age),
        .thrown => cloak.thrown_shade(pen, &upright.pistol_of(one), age, one.seed),
        .grave => if (age >= grave.throws_after)
            grave.loot_shade(pen, &upright.dug(one), age - grave.throws_after),
        .broken => |foe| {
            const dark: u32 = if (foe.sinks) quarters.sinks_after else quarters.whole_for;
            if (age < dark) return underfoot.oval(pen, at, 7);
            if (!foe.sinks) quarters.shade(pen, &upright.foe_of(one), age - dark, one.seed);
        },
        .bark, .bolt, .bite, .scar, .part, .split, .gold, .gust, .earth => {},
    }
}

fn his_shades(seen: *const Glimpse, on: anytype) void {
    const blade = &seen.cutlass.blade;
    switch (blade.where) {
        .hand => {},
        .stuck => {
            const stuck = upright.stuck_of(seen);
            stuck.shade(on);
        },
        .loose => upright.flung_of(seen).shade(on, seen.since(blade.since)),
    }
    if (seen.cutlass.flip) |*thrown| if (thrown.side == null) {
        const age = seen.since(thrown.thrown_at);
        const spot = upright.way_of(thrown).spot(age + 1);
        underfoot.oval(on, .{ spot.at[0], spot.at[1] + 1 }, 4);
    };
}
