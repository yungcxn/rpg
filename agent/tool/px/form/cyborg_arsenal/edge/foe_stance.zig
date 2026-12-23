//! a bite knocks the foe into a stance of its own: thrown back, pressed flat, tipped, off its feet

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");

const float = kit.float;

pub const Stance = struct {
    dx: f64 = 0,
    lift: f64 = 0,
    // px its top goes away from him
    lean: f64 = 0,
    // slope of its feet: over 0 the far side comes up, under 0 the near one
    tip: f64 = 0,
    // share of its height gone
    flat: f64 = 0,

    fn part(stance: Stance, share: f64) Stance {
        return .{
            .dx = @round(stance.dx * share),
            .lift = @round(stance.lift * share),
            .lean = stance.lean * share,
            .tip = stance.tip * share,
            .flat = stance.flat * share,
        };
    }
};

const chopped = [_]Stance{
    .{ .dx = 2, .tip = 0.3 },
    .{ .dx = 3, .flat = 0.34 },
    .{ .dx = 1, .tip = -0.3, .lift = 1 },
};
const lifted = [_]Stance{
    .{ .dx = 1, .tip = -0.28 },
    .{ .dx = 3, .tip = 0.26, .lift = 3 },
    .{ .dx = 2, .tip = -0.46, .lift = 3 },
};
const run_through = [_]Stance{
    .{ .dx = 3, .lean = 4 },
    .{ .dx = 1, .tip = 0.34, .lift = 1 },
    .{ .dx = 3, .flat = 0.25, .lean = -3 },
    .{ .dx = 2, .tip = -0.36, .lift = 3 },
};
const shell_struck = [_]Stance{
    .{ .dx = 3, .lean = 6 },
    .{ .dx = 2, .lean = -5, .flat = 0.2 },
    .{ .dx = 3, .lean = 5, .tip = -0.24 },
    .{ .dx = 2, .lean = -4, .tip = 0.26 },
    .{ .dx = 3, .lean = 7, .flat = 0.12 },
};

fn struck(bite: HitReel.Bite) Stance {
    if (bite.flown) return .{ .dx = 3, .lean = 5, .tip = -0.18 };
    if (bite.last) return switch (bite.cut) {
        .chop => .{ .flat = 0.32 },
        .back => .{ .tip = -0.55, .lift = 4 },
        .lance => .{ .tip = -0.3, .lift = 2 },
        .saw => .{ .dx = 3, .lean = 9, .tip = -0.26 },
    };
    return switch (bite.cut) {
        .chop => chopped[bite.nth % chopped.len],
        .back => lifted[bite.nth % lifted.len],
        .lance => run_through[bite.nth % run_through.len],
        .saw => shell_struck[bite.nth % shell_struck.len],
    };
}

/// how the foe stands `age` frames after a bite: held on it, then it falls back; `whole` leaves its
/// shape as it is at the last one
pub fn after(bite: HitReel.Bite, age: usize, whole: bool) Stance {
    const let_go: []const f64 = switch (bite.foe) {
        .heavy => &.{ 1, 1, 1, 0.85, 0.68, 0.5, 0.36, 0.24, 0.14, 0.06 },
        .crab => &.{ 1, 1, 0.8, 0.5, 0.25, 0.1 },
    };
    const falls: []const f64 = if (bite.last) let_go else &.{ 1, 1, 0.5, 0.25, 0.1 };
    var stance: Stance = if (age < falls.len) struck(bite).part(falls[age]) else .{};
    if (!bite.last) return stance;
    if (whole and bite.foe == .crab) {
        stance = .{ .lift = if (bite.cut == .lance) 0 else @min(3, stance.lift + 2) };
    }
    if (bite.cut == .back and age > 1) {
        stance.lift = @max(stance.lift, @round(kit.toss(float(age), 2.6, 0.62)));
    }
    return stance;
}

/// px the middle of a foe is off the ground in it
pub fn raised(stance: Stance, half: f64) f64 {
    return stance.lift + @round(@abs(stance.tip) * half);
}

/// a foe standing round `x`, `half` wide to each side, laid down in its stance
pub fn warp(to: Canvas, from: Canvas, x: f64, half: f64, tall: f64, stance: Stance) void {
    for (0..to.h) |row| for (0..to.w) |column| {
        const across = float(column) - x - stance.dx;
        const hinge = if (stance.tip > 0) across + half else half - across;
        const up = @round(@abs(stance.tip) * @max(0, hinge));
        const high = kit.ground - float(row) - stance.lift - up;
        if (high < 0) continue;
        const slid = across - @round(stance.lean * high / tall);
        const was = @round(high / (1 - stance.flat));
        const index = from.index_at(x + slid, kit.ground - was) orelse continue;
        if (index != 0) to.px[row * to.w + column] = index;
    };
}
