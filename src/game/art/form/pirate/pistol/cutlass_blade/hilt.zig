//! hilt, basket and pommel, the px behind and round his hand

const palette = @import("palette");
const Color = palette.Color;

/// px behind his hand, to each side of it
pub const behind = 9;
pub const wide = 6.2;

/// `u` along from his hand, `v` across, the edge's side is plus
pub fn at(level: u2, u: f64, v: f64) ?Color {
    return switch (level) {
        1 => plain(u, v),
        2 => brass(u, v),
        else => gold(u, v),
    };
}

fn plain(u: f64, v: f64) ?Color {
    if (u >= -4.5 and u < 0 and @abs(v) <= 0.9) return .rust;
    if (u >= -6 and u < -4.4 and @abs(v) < 1.6) return if (v < 0) .sand else .orange;
    if (u >= 0 and u < 1.8 and @abs(v) <= 4) return if (v < 1) .sand else .orange;
    const basket: f64 = if (u < -4) 2.8 else 4;
    if (u >= -5 and u < 0 and v > 2.4 and v <= basket) return if (u > -2.6) .sand else .orange;
    return null;
}

fn brass(u: f64, v: f64) ?Color {
    if (u >= -5 and u < 0 and @abs(v) <= 0.9) {
        return if (@as(i32, @intFromFloat(-u)) & 1 != 0) .red else .wine;
    }
    if (u >= -7 and u < -4.9 and @abs(v) < 2) return if (v < 0) .sand else .orange;
    if (u >= 0 and u < 2 and @abs(v) <= 5) return shaded(v, -2.4, 1);
    const basket: f64 = if (u < -4.4) 3.8 else 5;
    if (u >= -5.6 and u < 0 and v > 3 and v <= basket) return if (u > -2.8) .sand else .orange;
    return null;
}

fn gold(u: f64, v: f64) ?Color {
    if (u >= -6 and u < 0 and @abs(v) <= 1) {
        return if (@rem(@as(i32, @intFromFloat(-u)), 3) == 0) .ink else .red;
    }
    if (u >= -9 and u < -5.9 and @abs(v) < 2.6) return shaded(v, -1, 1);
    if (u >= 0 and u < 2.8 and @abs(v) <= 5.6) return shaded(v, -2, 1.4);
    // the horns of the guard
    if (u >= 2 and u < 6 and @abs(v) > 4 and @abs(v) <= wide) return if (v < 0) .sand else .orange;
    const basket: f64 = if (u < -5) 4.6 else 5.8;
    if (u >= -6.6 and u < 0 and v > 3.6 and v <= basket) return if (u > -3) .sand else .orange;
    return null;
}

fn shaded(v: f64, light: f64, dark: f64) Color {
    if (v < light) return .snow;
    return if (v < dark) .sand else .orange;
}
