//! what the werewolf carries from move to move: his weapon, how high he stands, a gallop to brake

const Beast = @This();

const combat = @import("../fight/combat.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_wolf = @import("../fight/form/wolf.zig");
const WolfStand = @import("../fight/form/wolf/Stand.zig");
const FightFormWolfChange = @import("../fight/form/wolf/Change.zig");

held: fight_form_wolf.Held = .{},
how: WolfStand = .{},
/// his change of weapon while he is in it, the player's `mode_ticks` its half's
change: FightFormWolfChange = .{},
/// the run that just ended was long enough to brake out of
halts: bool = false,
/// the side he looked to last: his change has pictures of that one alone
left: bool = false,
/// he stands in his own night: black but for eyes and claws
dark: bool = false,
/// his pack goes over him where he lies: nothing reaches him
covered: bool = false,

/// a run this long ends in a halt
const halts_after = 12;

/// a dash and a gallop put him back on all fours, whatever he does then starts low; a spring
/// stays wound, the earth in his tree's roots
pub fn drops(self: *Beast) void {
    if (self.sinks()) self.how.count = 0;
}

/// a blow taken costs him a step of his height
pub fn struck(self: *Beast) void {
    if (self.sinks()) self.how.count -|= 1;
}

// his height is in his own legs
fn sinks(self: *const Beast) bool {
    return switch (self.held.set) {
        .claws, .night => true,
        .jaw, .tree, .bone, .howl, .ring => false,
    };
}

/// the change begins; false: he has no other weapon
pub fn changes(self: *Beast) bool {
    self.change = .begin(self.held);
    return self.change.to != self.change.from;
}

/// the tick its first half begins at: a tree that stands or lies elsewhere is not in his mouth,
/// nothing of it is left to let go
pub fn leaves_from(self: *const Beast) u32 {
    const gone = self.held.set == .tree and self.how.tree != .held;
    return if (gone) FightFormWolfChange.lands_at(.off, .tree, self.held.levels) else 0;
}

/// from the tick the old weapon is gone the new one is his, fresh
pub fn takes_up(self: *Beast, ticks: u32) void {
    const gone = self.change.is_off(ticks, self.held.levels);
    if (self.held.set == self.change.to or !gone) return;
    self.held.set = self.change.to;
    self.how = .{};
}

pub fn ran(self: *Beast, ticks: u16) void {
    self.halts = ticks >= halts_after;
}

pub fn looks(self: *Beast, dir: SheetStrip.Dir) void {
    self.left = switch (dir) {
        .left => true,
        .right => false,
        .down, .up => return,
    };
}

/// the move a press gives where he stands
pub fn pressed(self: *const Beast, move: combat.Move) combat.Move {
    return switch (self.held.set) {
        inline else => |set| fight_form_wolf.files.get(set).pressed(move, self.how),
    };
}

/// whether the key still held goes on into `held` as he stands
pub fn holds(self: *const Beast, held: combat.Move) bool {
    return switch (self.held.set) {
        inline else => |set| fight_form_wolf.files.get(set).holds(held, self.how),
    };
}

/// a held move in stretches is at the end of one
pub fn round_over(self: *const Beast, ticks: u32, gain: usize) bool {
    return switch (self.held.set) {
        .jaw => fight_form_wolf.files.get(.jaw).round_over(ticks),
        .bone => fight_form_wolf.files.get(.bone).round_over(ticks, gain),
        .howl => fight_form_wolf.files.get(.howl).round_over(ticks, self.how, gain),
        .claws, .night, .tree, .ring => true,
    };
}

/// between two stretches the stick turns him; the bone in the ground holds him where he is, on
/// the ring his way turns him
pub fn turns(self: *const Beast) bool {
    return self.held.set != .bone and self.held.set != .ring;
}

/// tick `ticks` of a move of his may leave him higher or lower
pub fn moves_on(self: *Beast, move: combat.Move, landed: bool, ticks: u32, gain: usize) void {
    if (ticks == 0) self.how.from = self.how.count;
    if (ticks == 1) self.how.turn = self.next_turn(move, gain);
    self.how.count = switch (self.held.set) {
        inline else => |set| fight_form_wolf.files.get(set).stands(
            move,
            self.how,
            landed,
            ticks,
            gain,
        ),
    } orelse return;
}

/// the stick leans what he lets out of him to a side
pub fn steers(
    self: *Beast,
    move: combat.Move,
    stick: @Vector(2, i32),
    ticks: u32,
    gain: usize,
    dir: SheetStrip.Dir,
) void {
    if (self.held.set != .howl) return;
    const howl = fight_form_wolf.files.get(.howl);
    self.how.lean = howl.leans(move, self.how, dir, stick, ticks, gain);
}

// anything but a light starts them over
fn next_turn(self: *const Beast, move: combat.Move, gain: usize) u2 {
    switch (self.held.set) {
        inline .tree, .bone => |set| return fight_form_wolf.files.get(set).next_turn(move),
        .howl => return fight_form_wolf.files.get(.howl).next_turn(move, gain),
        .claws, .night, .jaw, .ring => {},
    }
    if (move == .light1) return 1;
    return if (move == .light2) 2 else 0;
}
