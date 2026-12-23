//! the scene all three takes share: who stands where, what lies over what

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");
const ribbon_blade = @import("ribbon_blade.zig");
const foe_stance = @import("foe_stance.zig");
const crescent_light = @import("crescent_light.zig");
const zero_saber = @import("zero_saber.zig");
const swept_blade = @import("swept_blade.zig");
const cutout = @import("cutout.zig");

const float = kit.float;

/// a foe on its own layer, before a take cuts, stamps or lights it
pub const Shown = struct {
    layer: Canvas,
    foe: HitReel.Foe,
    x: f64,
    lift: f64,
    // frames since the last bite, null before the first
    bitten: ?usize,
    bites: []const HitReel.Bite,
    // frames since the lance threw it, null while it lives
    thrown: ?usize,
};

pub const Take = struct {
    rhythm: HitReel.Rhythm,
    // frames a felled foe is drawn after it lands
    lies: usize = 0,
    // a felled foe turns over in the air
    tumbles: bool = true,
    // on the grass, under all
    under: *const fn (Canvas, *const HitReel, usize) void,
    behind: *const fn (Canvas, *const HitReel, usize) void,
    foe: *const fn (Canvas, *const HitReel, usize, Shown) void,
    front: *const fn (Canvas, *const HitReel, usize) void,
    // on the blade, under its light
    edge: ?*const fn (Canvas, *const HitReel, usize) void = null,
};

/// `smeared` false: the ribbon and the blade of the rounds before
pub fn play(
    cast: kit.Cast,
    out: []Canvas,
    level: usize,
    take: Take,
    smeared: bool,
) !void {
    const reel = HitReel.film(cast, level, take.rhythm);
    if (print) log(&reel);
    for (out, 0..) |c, t| {
        const step = reel.steps[t];
        take.under(c, &reel, t);
        const ribbon = if (smeared) null else step.ribbon;
        const free = ribbon != null and since_last(&reel, t) != null;
        // whole behind the burst, then over it
        if (ribbon) |r| if (free == (r.age == 0)) ribbon_blade.ribbon(c, &reel, r);
        try dust(c, &reel, t);
        ribbon_blade.lance(c, &reel, step, false);
        take.behind(c, &reel, t);
        if (ribbon) |r| if (free and r.age > 0) ribbon_blade.ribbon(c, &reel, r);
        for ([_]HitReel.Foe{ .heavy, .crab }) |foe| try stand(c, &reel, t, foe, take);
        if (ribbon) |r| if (!free and r.age == 0) ribbon_blade.ribbon(c, &reel, r);
        if (smeared) try smears(c, &reel, t);
        ghosts(c, &reel, t);
        cyborg_ideas.body(c, cast, step.pose, null);
        if (smeared) try blade(c, &reel, t) else {
            ribbon_blade.lance(c, &reel, step, true);
            if (take.edge) |edge| edge(c, &reel, t);
            try ribbon_blade.draw(c, &reel, step, fresh_bite(&reel, t));
        }
        take.front(c, &reel, t);
    }
}

// over the foe, under him: the light is where the blade is
fn smears(c: Canvas, reel: *const HitReel, t: usize) !void {
    const bites = reel.bites[0..reel.bite_count];
    for (bites, 0..) |bite, i| {
        if (bite.flown or t + 1 < bite.at) continue;
        if (bite.cut == .lance) {
            if (t >= bite.at) try bow_wave(c, reel, bite, t - bite.at);
        } else if (bite.nth == 0) try smear(c, reel, bites[i..], t);
    }
}

// degrees under level where the back chop's light begins while it bites
const under_blade = 22;

// one smear a cut: it comes with the blade, hangs on it while it bites, each bite feeds it, and
// the last one lets it go
fn smear(c: Canvas, reel: *const HitReel, bites: []const HitReel.Bite, t: usize) !void {
    const grown = float(reel.level);
    const first = bites[0];
    var newest = first;
    for (bites) |bite| {
        if (bite.cut != first.cut or bite.at > t) break;
        newest = bite;
        if (bite.last) break;
    }
    const step = reel.steps[if (newest.last) newest.at else t];
    const since_bite = t -| newest.at;
    const span = @abs(step.angle - first.from);
    // none behind his back, or he seems to hold a second blade there
    const behind_him = @max(0, first.from - 90) / span;
    const worn = if (newest.last) 0 else 0.03 * float(@min(10, t -| first.at));
    var swing: swept_blade.Swing = .{
        .hand = step.hand,
        .from = first.from,
        .to = step.angle,
        .reach = reel.reach() + 2,
        .thick = 5 + grown + 1.2 * float(newest.nth),
        .tail = behind_him + worn,
        .age = 0,
        .life = 8,
        .seed = first.at,
    };
    if (newest.last) {
        swing.reach += 3 + grown;
        swing.thick = 9 + 1.5 * grown;
        swing.age = since_bite;
    } else if (t > first.at) {
        swing.held = since_bite;
        // stuck in a body the back chop keeps only what is on the blade, none stands on the grass
        if (first.cut == .back) {
            swing.tail = @max(0, first.from - under_blade) / span;
            swing.single = true;
        }
    }
    swept_blade.draw(c, try kit.fresh(reel.cast), reel.level, swing);
}

// a thrust smears along itself: its moon lies round the point, the horns run back along him
fn bow_wave(c: Canvas, reel: *const HitReel, bite: HitReel.Bite, age: usize) !void {
    const grown = float(reel.level);
    const life: usize = if (bite.last) 7 else 3;
    if (age >= life) return;
    const step = reel.steps[bite.at + age];
    const ahead = if (bite.last) 24 + 3 * grown else 15 + 2 * grown;
    const tall = if (bite.last) 12 + 2 * grown else 7 + grown;
    const layer = try kit.fresh(reel.cast);
    crescent_light.draw(layer, reel.level, .{
        .at = .{ step.hand[0] + reel.reach() + 3 - ahead, step.hand[1] },
        .ahead = ahead,
        .up = tall,
        .down = tall * 0.8,
        .from = -96,
        .to = 96,
        .thick = if (bite.last) 6 + grown else 3 + grown * 0.5,
        .belly = 0.5,
        .age = age,
        .life = life,
        .seed = bite.at,
    });
    kit.lay(c, layer, cutout.ramps[reel.level][3], swept_blade.floor);
}

fn blade(c: Canvas, reel: *const HitReel, t: usize) !void {
    const step = reel.steps[t];
    const runs = if (step.ribbon) |r| r.cut == .lance else false;
    const ahead = ([4]f64{ 1, 0.7, 0.4, 0.2 })[if (runs) @min(3, step.ribbon.?.age) else 0];
    zero_saber.draw(c, try kit.fresh(reel.cast), .{
        .level = reel.level,
        .hand = step.hand,
        .angle = step.angle,
        .long = (reel.reach() - 1.5) * step.seen,
        .struck = fresh_bite(reel, t) == 0,
        .ahead = if (runs) ahead * (4 + 4 * float(reel.level)) else 0,
    });
    if (step.load) |load| ribbon_blade.glint(c, reel, step, load);
}

const print = false;

fn log(reel: *const HitReel) void {
    for (reel.bites[0..reel.bite_count]) |bite| {
        if (bite.cut == .saw and bite.nth == 0) {
            std.debug.print("{d}:4 ", .{reel.thrown_at + flight});
        }
        std.debug.print("{d}:{d} ", .{ bite.at, bite.strength });
    }
    std.debug.print("used {d}\n", .{reel.count});
}

fn fresh_bite(reel: *const HitReel, t: usize) ?usize {
    var found: ?usize = null;
    for (reel.bites[0..reel.bite_count]) |bite| {
        if (bite.at <= t and !bite.flown) found = t - bite.at;
    }
    return found;
}

fn since_last(reel: *const HitReel, t: usize) ?usize {
    for (reel.bites[0..reel.bite_count]) |bite| {
        if (bite.last and t >= bite.at and t - bite.at < 9) return t - bite.at;
    }
    return null;
}

fn stand(c: Canvas, reel: *const HitReel, t: usize, foe: HitReel.Foe, take: Take) !void {
    var list: [48]HitReel.Bite = undefined;
    const bites = reel.fallen(foe, t, &list);
    const thrown = if (foe == .crab) kit.since(t, reel.thrown_at) else null;
    if (thrown) |age| if (age > flight + take.lies) return;
    const bitten: ?usize = if (bites.len > 0) t - bites[bites.len - 1].at else null;
    const x = reel.spot(foe, t);
    var stance: foe_stance.Stance = .{};
    if (bitten) |age| {
        stance = foe_stance.after(bites[bites.len - 1], age, !take.tumbles);
        // it trembles on the blade that is drawn for the last bite
        if (reel.steps[t].load != null and !bites[bites.len - 1].flown) stance.dx += float(t % 2);
    }
    const lift = if (thrown) |age| hop(age) else 0;
    if (thrown == null) {
        form_fx.shade(c, x + stance.dx, kit.ground + 1, if (foe == .crab) 7 else 9);
    } else if (lift > 0) form_fx.shade(c, x, kit.ground + 1, @max(3, 7 - lift * 0.2));
    const stood = try kit.fresh(reel.cast);
    const reels = bitten != null and bitten.? < 9;
    if (foe == .crab) {
        const comes = t < 6;
        const own = if (bites.len > 0) bites[bites.len - 1].nth % 3 else 0;
        const pose = if (thrown != null) 1 else own;
        try kit.crab(stood, reel.cast, t, x + @as(f64, if (comes) 6 - float(t) else 0), .{
            .hurt = if (reels or thrown != null) pose else null,
            .walk = if (comes) t / 2 else null,
            .floor_shade = false,
        });
    } else {
        // head down it is another picture than thrown back
        const back = stance.lean > 2;
        try kit.banger(stood, reel.cast, t, x, .{ .hurt = if (reels and back) 0 else null });
        wipe_shade(stood);
    }
    if (thrown) |age| stance = .{
        .lift = lift,
        .tip = if (take.tumbles and age < flight) turned[age] else 0,
        .flat = if (take.lies == 1 and age >= flight) 0.4 else 0,
    };
    const layer = try kit.fresh(reel.cast);
    const half: f64 = if (foe == .crab) 10 else 7;
    foe_stance.warp(layer, stood, x, half, if (foe == .crab) 14 else 27, stance);
    take.foe(c, reel, t, .{
        .layer = layer,
        .foe = foe,
        .x = x + stance.dx,
        .lift = lift,
        .bitten = bitten,
        .bites = bites,
        .thrown = thrown,
    });
}

// kit.banger brings its shadow along: it stays on the grass, not on the cut foe
fn wipe_shade(layer: Canvas) void {
    const from: usize = @intFromFloat(kit.ground + 1);
    @memset(layer.px[from * layer.w ..], 0);
}

pub const flight = 11;

// thrown up it hangs, then drops 3, 5 and 8 px a frame
const thrown_up = [flight]f64{ 5, 9, 12, 14, 15, 16, 16, 16, 16, 13, 8 };
const turned = [flight]f64{ -0.5, -0.5, -0.46, -0.4, -0.32, -0.2, -0.06, 0.08, 0.2, 0.26, 0.12 };

fn hop(age: usize) f64 {
    if (age < flight) return thrown_up[age];
    return @max(0, 2 - @abs(float(age) - flight - 2));
}

fn ghosts(c: Canvas, reel: *const HitReel, t: usize) void {
    const pose = reel.steps[t].pose;
    if (!cyborg_ideas.is(pose.move, "sb_lance") or (pose.frame != 2 and pose.frame != 5)) return;
    const colors = ([3][3]kit.Color{
        .{ .sky, .blue, .navy }, .{ .pink, .red, .wine }, .{ .snow, .lime, .navy },
    })[reel.level];
    for (colors, 1..) |color, back| {
        const from = reel.steps[t -| back].pose;
        if (from.x >= pose.x - 3) continue;
        const rig = reel.cast.rig(from.move);
        const keep = 0.75 - 0.16 * float(back);
        form_fx.ghost(c, rig, from.frame, from.x, kit.ground, color, keep);
    }
}

fn dust(c: Canvas, reel: *const HitReel, t: usize) !void {
    for (reel.steps, 0..) |step, at| {
        const skid = step.skid orelse continue;
        if (skid % 2 != 0 or at > t) continue;
        kit.puff(c, step.pose.x + 6, kit.ground - 1, 2.6, t - at, 13, at);
    }
    for (reel.bites[0..reel.bite_count]) |bite| {
        if (!bite.last or t < bite.at) continue;
        const age = t - bite.at;
        // the blade goes on into the ground, or his heel digs in
        if (bite.cut == .chop or bite.cut == .saw) {
            const tip = kit.polar(reel.steps[bite.at].hand, bite.angle, reel.reach());
            kit.clods(c, .{ tip[0], kit.ground - 1 }, age, bite.at, .{
                .n = 3 + reel.level * 2,
                .up = 2.2 + float(reel.level) * 0.5,
                .lean = 0.8,
                .grass = true,
            });
        }
    }
}

/// a layer laid down as it is
pub fn lay_plain(c: Canvas, layer: Canvas) void {
    for (layer.px, c.px) |from, *to| if (from != 0) {
        to.* = from;
    };
}
