//! sheet cells of the collie: trot, crouch, nip, drive and whistle

const art_mob_crab = @import("crab.zig");

pub const feet_up = 7;
pub const trot = art_mob_crab.strips(.{ .{ 8, 22 }, .{ 68, 22 }, .{ 32, 24 } }, 4);
pub const crouch = art_mob_crab.strips(.{ .{ 24, 22 }, .{ 96, 22 }, .{ 48, 24 } }, 2);
pub const nip = art_mob_crab.strips(.{ .{ 32, 22 }, .{ 8, 24 }, .{ 56, 24 } }, 2);
pub const drive = art_mob_crab.strips(.{ .{ 40, 22 }, .{ 84, 22 }, .{ 64, 24 } }, 3);
pub const hurt = art_mob_crab.strips(.{ .{ 52, 22 }, .{ 16, 24 }, .{ 76, 24 } }, 2);
pub const whistle = art_mob_crab.strips(.{ .{ 60, 22 }, .{ 24, 24 }, .{ 84, 24 } }, 2);
pub const death = art_mob_crab.one(92, 24, 3);
pub const Nip = enum(u8) { dart, recover };
pub const Drive = enum(u8) { wind, gallop };
pub const Hurt = enum(u8) { hit, dazed };
pub const Whistle = enum(u8) { lit, dark };
