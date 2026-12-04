// the robot kinds, states, events and hit results.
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
};
pub const Kind = enum { grazer, crab, collie, banger, tripod };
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
};
pub const Hit = enum { none, clink, chip, broke, down };

pub const Role = enum { none, member, leader };
