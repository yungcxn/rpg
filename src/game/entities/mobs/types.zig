//! the mob kinds, states, events and hit results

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
pub const Kind = enum { grazer, crab, collie, banger, tripod, kite, pigeonhole };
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
