//! the clips' own noise: rust, clods and cracks lie where the user saw them

/// workfiles/art/pirate/scene.py noise2, 0 to 1
pub fn at(x: i32, y: i32, seed: i64) f64 {
    const mixed = @as(i64, x) * 374761393 + @as(i64, y) * 668265263 + seed * 1442695041;
    var v: u64 = @as(u32, @truncate(@as(u64, @bitCast(mixed))));
    v = (v ^ (v >> 13)) * 1274126177 & 0xffff_ffff;
    return @as(f64, @floatFromInt((v ^ (v >> 16)) & 1023)) / 1023;
}

/// the same, smooth over cells of 3 px
pub fn soft(x: f64, y: f64, seed: i64) f64 {
    const column = @floor(x / 3);
    const row = @floor(y / 3);
    const i: i32 = @intFromFloat(column);
    const j: i32 = @intFromFloat(row);
    const across = x / 3 - column;
    const upper = at(i, j, seed) + (at(i + 1, j, seed) - at(i, j, seed)) * across;
    const lower = at(i, j + 1, seed) + (at(i + 1, j + 1, seed) - at(i, j + 1, seed)) * across;
    return upper + (lower - upper) * (y / 3 - row);
}
