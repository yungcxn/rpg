//! the sheet's ground stamps: a leaf the build's derive tool reads (plateaus get their elevation)

pub const Stamp = struct { tx: u8, ty: u8, w: u8, h: u8 };
pub const stamps = struct {
    pub const pond: Stamp = .{ .tx = 9, .ty = 0, .w = 3, .h = 6 };
    pub const puddle: Stamp = .{ .tx = 0, .ty = 57, .w = 4, .h = 2 };
    pub const ring: Stamp = .{ .tx = 13, .ty = 0, .w = 3, .h = 3 };
    pub const gorge: Stamp = .{ .tx = 21, .ty = 0, .w = 3, .h = 4 };
    pub const plateau_ramps: Stamp = .{ .tx = 46, .ty = 65, .w = 11, .h = 9 };
    pub const plateau_1: Stamp = .{ .tx = 59, .ty = 65, .w = 9, .h = 8 };
    pub const plateau_2: Stamp = .{ .tx = 68, .ty = 65, .w = 9, .h = 9 };
    pub const plateau_3: Stamp = .{ .tx = 77, .ty = 65, .w = 9, .h = 10 };
    pub const plateau_4: Stamp = .{ .tx = 86, .ty = 65, .w = 9, .h = 11 };
    pub const plateau_5: Stamp = .{ .tx = 95, .ty = 65, .w = 9, .h = 11 };
};
