//! level 1: a swivel gun of iron, its tiller behind it, rope round it

const Px = @import("Px.zig");
const barrel = @import("../barrel.zig");

loaded: bool,
fresh: bool,

const Plating = @This();

const band = 8;

pub fn of(gun: barrel.Gun) Plating {
    return .{ .loaded = gun.loads > 0, .fresh = gun.fresh };
}

pub fn room(_: Plating) Px.Room {
    return .{ .behind = -14, .ahead = 15, .over = -4.3, .under = 4.3 };
}

pub fn at(iron: Plating, u: f64, v: f64) ?Px {
    if (u > -14 and u < -6) {
        const off = v - 0.02 * (u + 6) * (u + 6);
        const half: f64 = if (u < -12) 2 else 1;
        if (@abs(off) >= half) return null;
        return .lit(if (off < 0) .sky else .navy);
    }
    if (u < -6 or u > 15) return null;
    if (u >= 0.5 and u < 7) {
        if (@abs(v) >= 4.2) return null;
        const strand = @as(u32, @intFromFloat(u * 1.1 + v * 0.8 + 20)) % 3;
        return .lit(if (strand == 2) .rust else .sand);
    }
    if (u >= band and u < band + 3.5) {
        if (iron.loaded and @abs(v) < 4) {
            if (iron.fresh) return .hot(.snow);
            return .lit(if (v < 1) .snow else .sky);
        }
        if (@abs(v) < 3.6) return .lit(if (u > 9 and u < 10.5) .ink else .navy);
    }
    const breech = 3.1 - @max(0, -3 - u) * 0.5;
    const half = if (u < 12) breech else 4.3;
    if (@abs(v) > half) return null;
    const along: i32 = @intFromFloat(@trunc(u));
    if (v < 1.1 - half and @mod(along, 6) == 1) return .lit(.snow);
    if (v < 1.6 - half) return .lit(.sky);
    return .lit(if (v < 1) .blue else .navy);
}
