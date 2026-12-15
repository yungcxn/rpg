//! the mob kinds, states, events and hit results

const std = @import("std");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

// the band around the view mobs run in: the view plus 14 tiles all round
pub const band_padding_px: f32 = 14 * engine_shaders_layout.tile_px;

pub const max = 16;
pub const State = enum(u8) {
    patrol,
    alert,
    chase,
    windup,
    lunge,
    recover,
    stagger,
    open,
    down,
    gap,
    again,
    guard,
    flipped,
    brace,
    hiss,
    bang,
    vent,
    turn,
    plant,
    count,
    burst,
    cool,
    fold,
    blind,
    roll,
    fetch,
    file,
};
// the mob kinds, one file each with its row and sounds (kinds.zig, cues.zig); their order is
// the Kind's
const kind_files = struct {
    pub const grazer = @import("grazer.zig");
    pub const crab = @import("crab.zig");
    pub const collie = @import("collie.zig");
    pub const banger = @import("banger.zig");
    pub const tripod = @import("tripod.zig");
    pub const kite = @import("kite.zig");
    pub const pigeonhole = @import("pigeonhole.zig");
};
pub const Kind = std.meta.DeclEnum(kind_files);

pub fn kind_file(comptime kind: Kind) type {
    return @field(kind_files, @tagName(kind));
}
pub const Event = enum {
    alert,
    windup,
    lunge,
    hiss,
    bang,
    vent,
    ring,
    plant,
    burst,
    lost,
    cool,
    fold,
    wake,
    brake,
    blind,
    slam,
    bump,
    fetch,
    caught,
    jammed,
    scent,
};
pub const Hit = enum {
    none,
    clink,
    chip,
    broke,
    down,
    turned,
    rolled,
    slipped,
    toppled,
    wound,
    cracked,
    hauled,
};

pub const Role = enum { none, member, leader };
