//! 2d float vector helpers and the tick hash of the robots

pub const min_len = 0.001;

pub fn toward(from: [2]f32, to: [2]f32, most: f32) [2]f32 {
    const d = distance(from, to);
    if (d <= most) return to;
    return .{ from[0] + (to[0] - from[0]) * most / d, from[1] + (to[1] - from[1]) * most / d };
}

pub fn unit(v: [2]f32) [2]f32 {
    const len = @sqrt(v[0] * v[0] + v[1] * v[1]);
    if (len < min_len) return .{ 0, 1 };
    return .{ v[0] / len, v[1] / len };
}

pub fn scale(v: [2]f32, k: f32) [2]f32 {
    return .{ v[0] * k, v[1] * k };
}

pub fn distance(a: [2]f32, b: [2]f32) f32 {
    return @sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
}

pub fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

pub fn overlaps(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}
