p='/home/can/Documents/rpg/src/game/Player.zig'
s=open(p).read()
def rep(a,b,n=1):
    global s
    if a not in s: raise SystemExit('missing: '+a[:80])
    s=s.replace(a,b,n)
rep('''pub const Mode = enum { idle, walk, run, roll, attack };''','''pub const Mode = enum { idle, walk, run, roll, attack, morph };''')
rep('''pub const roll_speed = 2.5;''','''pub const roll_speed = 2.5;
// the werewolf is quicker on foot and dashes further
const wolf_walk = 1.4;
const wolf_run = 2.4;
const wolf_dash = 3.2;
// ticks of the change into the wolf and back (invulnerable while it plays)
pub const morph_in = 40;
pub const morph_out = 30;''')
rep('''    // the next weapon in hand (only while free)
    swap: bool = false,
};''','''    // the next weapon in hand (only while free)
    swap: bool = false,
    // change into the wolf or back (the game checks the gauge; only while free)
    morph: bool = false,
};''')
rep('''// the weapon in hand and the move while `mode == .attack`
weapon: Weapon = .rusty,''','''// the werewolf form (its own move table), and where a running change goes
wolf: bool = false,
morph_to: bool = false,
// the weapon in hand and the move while `mode == .attack`
weapon: Weapon = .rusty,''')
rep('''denied: bool = false,
swapped: bool = false,''','''denied: bool = false,
swapped: bool = false,
// a change into or out of the wolf began this tick / finished this tick
morphing: bool = false,
morphed: bool = false,''')
rep('''    self.denied = false;
    self.swapped = false;''','''    self.denied = false;
    self.swapped = false;
    self.morphing = false;
    self.morphed = false;''')
rep('''        .attack => if (self.attack_tick(in, solid)) return,
        else => {},
    }''','''        .attack => if (self.attack_tick(in, solid)) return,
        .morph => {
            self.mode_ticks += 1;
            if (self.mode_ticks < self.morph_len()) return;
            self.wolf = self.morph_to;
            self.morphed = true;
            self.set_mode(.idle);
        },
        else => {},
    }''')
rep('''    if (in.swap) {
        const n = std.enums.values(Weapon).len;
        self.weapon = @enumFromInt((@intFromEnum(self.weapon) + 1) % n);
        self.swapped = true;
    }''','''    if (in.morph) {
        self.set_mode(.morph);
        self.mode_ticks = 0;
        self.morph_to = !self.wolf;
        self.morphing = true;
        self.buffered = .none;
        return;
    }
    if (in.swap and !self.wolf) {
        self.weapon = @enumFromInt((@intFromEnum(self.weapon) + 1) % combat.weapons);
        self.swapped = true;
    }''')
rep('''        const base: f32 = if (next == .run) run_speed else walk_speed;''','''        const base: f32 = if (self.wolf)
            (if (next == .run) wolf_run else wolf_walk)
        else if (next == .run) run_speed else walk_speed;''')
rep('''        .parry => .parry,
        .spell => .bolt1,''','''        .parry => .parry,
        .spell => if (self.wolf) .howl else .bolt1,''')
rep('''    const press = self.buffered;
    if (press == .none) return false;''','''    const press = self.buffered;
    if (press == .none) return false;
    // the wolf has no blade to parry with
    if (self.wolf and press == .parry) {
        self.buffered = .none;
        return false;
    }''')
rep('''        self.roll_vel = .{ dir[0] * roll_speed, dir[1] * roll_speed };''','''        const speed: f32 = if (self.wolf) wolf_dash else roll_speed;
        self.roll_vel = .{ dir[0] * speed, dir[1] * speed };''')
rep('''pub fn spec(self: *const Player) combat.Spec {
    return combat.spec(self.weapon, self.move);
}''','''pub fn spec(self: *const Player) combat.Spec {
    return combat.spec(if (self.wolf) .wolf else self.weapon, self.move);
}

fn morph_len(self: *const Player) u32 {
    return if (self.morph_to) morph_in else morph_out;
}''')
rep('''pub fn invulnerable(self: *const Player) bool {
    if (self.mode == .attack) return self.spec().invulnerable;''','''pub fn invulnerable(self: *const Player) bool {
    if (self.mode == .morph) return true;
    if (self.mode == .attack) return self.spec().invulnerable;''')
a=s.index('pub fn strip(self: *const Player) art.Strip {')
b=s.index('// the blade is out (it hits) for the active ticks of a move that has one')
s=s[:a]+'''pub fn strip(self: *const Player) art.Strip {
    if (self.mode == .morph) return art.wolf.morph;
    const look = if (self.wolf) art.wolf.look else art.player.look;
    if (self.flinching()) {
        const flash = @abs(self.knock[0]) + @abs(self.knock[1]) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(self.dir);
    }
    return switch (self.mode) {
        .idle => look.idle.get(self.dir),
        .walk, .run => look.move.get(self.dir),
        .roll => look.roll.get(self.dir),
        .attack => if (self.wolf) self.wolf_attack().get(self.dir) else look.swing.get(self.dir),
        .morph => unreachable,
    };
}

// the wolf's attack body: claws, the pounce (heavy, charge, charged) or the howl
fn wolf_attack(self: *const Player) art.Strips {
    return switch (self.move) {
        .heavy, .charge, .charged => art.wolf.pounce,
        .howl => art.wolf.howl,
        else => art.wolf.look.swing,
    };
}

'''+s[b:]
rep('''pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => idle_frame_ticks,
        .walk => walk_frame_ticks,
        .run => run_frame_ticks,
        .roll => roll_frame_ticks,
        .attack => return swing_body[self.swing_phase()],
    };
    return (self.mode_ticks / per) % self.strip().frames;
}''','''pub fn frame(self: *const Player) u32 {
    const per: u32 = switch (self.mode) {
        .idle => idle_frame_ticks,
        .walk => walk_frame_ticks,
        .run => run_frame_ticks,
        .roll => if (self.wolf) roll_ticks / art.wolf.dash_frames else roll_frame_ticks,
        .attack => return if (self.wolf) self.wolf_frame() else swing_body[self.swing_phase()],
        .morph => {
            // the change plays forward into the wolf, backward out of it
            const n = art.wolf.morph.frames;
            const f = self.mode_ticks * n / self.morph_len();
            return if (self.morph_to) f else n - 1 - f;
        },
    };
    return (self.mode_ticks / per) % self.strip().frames;
}

// pounce: crouch (wind up, the charge), leap (blade out), land; howl: rear, then howl;
// claws: the swing's body frames
fn wolf_frame(self: *const Player) u32 {
    const s = self.spec();
    const t = self.mode_ticks;
    return switch (self.move) {
        .charge => 0,
        .heavy, .charged => if (t < s.windup) 0 else if (s.out(t)) 1 else 2,
        .howl => if (t < s.windup) 0 else 1,
        else => swing_body[self.swing_phase()],
    };
}''')
rep('''pub fn sprite_at(self: *const Player, t: f32) art.Sprite {
    const x = self.prev_pos[0] + (self.pos[0] - self.prev_pos[0]) * t;
    const y = self.prev_pos[1] + (self.pos[1] - self.prev_pos[1]) * t;
    return art.sprite(x, y, art.strip_cell(self.strip(), self.frame()), 1, 2);
}''','''pub fn sprite_at(self: *const Player, t: f32) art.Sprite {
    const x = self.prev_pos[0] + (self.pos[0] - self.prev_pos[0]) * t;
    const y = self.prev_pos[1] + (self.pos[1] - self.prev_pos[1]) * t;
    const cell = art.strip_cell(self.strip(), self.frame());
    // the wolf (and the change) is 2x2 tiles, on the same feet
    if (self.wolf or self.mode == .morph) return art.sprite(x - wolf_wide, y, cell, 2, 2);
    return art.sprite(x, y, cell, 1, 2);
}

const wolf_wide = tile_px / 2;''')
open(p,'w').write(s)
print('ok')
