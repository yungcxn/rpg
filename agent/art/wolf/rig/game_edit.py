p='/home/can/Documents/rpg/src/game/Game.zig'
s=open(p).read()
def rep(a,b,n=1):
    global s
    if a not in s: raise SystemExit('missing: '+a[:80])
    s=s.replace(a,b,n)
rep('''// mana: spells cost it, landed blade hits fill it
mana: f32 = combat.max_mana,''','''// mana: spells cost it, landed blade hits fill it
mana: f32 = combat.max_mana,
// the werewolf gauge in ticks of wolf time: it drains while a wolf, refills while human
wolf_time: f32 = wolf_max,''')
rep('''const nova_sparks = 10;''','''const nova_sparks = 10;
// wolf time: 40 s full, empty to full in 120 s, a change needs a quarter, a howl costs
// 5 s; the howl staggers robots this close
pub const wolf_max = 40.0 * 60.0;
const wolf_refill = wolf_max / (120.0 * 60.0);
pub const wolf_min = wolf_max / 4.0;
const howl_cost = 5.0 * 60.0;
pub const howl_radius = 56.0;''')
rep('''// the last nova: where, and ticks since it went off (its ring grows for `nova_ticks`)
nova_at: [2]f32 = .{ 0, 0 },
nova_age: u8 = nova_ticks,''','''// the last nova or howl: where, which, and ticks since it went off (its ring grows for
// `nova_ticks`)
nova_at: [2]f32 = .{ 0, 0 },
nova_age: u8 = nova_ticks,
nova_howl: bool = false,''')
rep('''        .swap = actions.contains(.swap) and !self.prev.contains(.swap),
    };''','''        .swap = actions.contains(.swap) and !self.prev.contains(.swap),
        .morph = actions.contains(.morph) and !self.prev.contains(.morph),
    };''')
rep('''    in.mana = self.mana;
    in.riposte_ok = self.riposte_target() != null;''','''    in.mana = self.mana;
    in.riposte_ok = self.riposte_target() != null;
    // a change needs a quarter of the gauge; an empty one forces the wolf back
    const wolf = self.player.wolf;
    if (in.morph and !wolf and self.wolf_time < wolf_min) {
        in.morph = false;
        self.sounds.insert(.tired);
    }
    if (wolf and self.wolf_time <= 0) in.morph = true;''')
rep('''    if (self.player.mode == .roll and !was_rolling) {
        self.sounds.insert(.roll);
        self.spend(roll_cost);
    }''','''    if (self.player.mode == .roll and !was_rolling) {
        self.sounds.insert(.roll);
        self.spend(if (self.player.wolf) wolf_dash_cost else roll_cost);
    }
    if (self.player.morphing) {
        self.sounds.insert(if (self.player.morph_to) .morph_in else .morph_out);
        self.spray(self.ear(), .spark, 8, 1.2);
    }
    self.wolf_gauge();''')
rep('''const roll_cost = 25.0;''','''const roll_cost = 25.0;
const wolf_dash_cost = 15.0;''')
rep('''        if (m != .parry and sp.cast == .none) self.sounds.insert(switch (self.player.weapon) {
            .rusty => .swing,
            .great => .swing_great,
            .saber => .swing_saber,
        });''','''        if (m != .parry and sp.cast == .none) self.sounds.insert(switch (self.player.fighter()) {
            .rusty => .swing,
            .great => .swing_great,
            .saber => .swing_saber,
            .wolf => .claw,
        });''')
rep('''        const damage = s.damage + combat.robot_bonus(self.player.weapon);
        self.hit_robot(i, damage, self.ear(), switch (self.player.weapon) {
            .rusty => .clank,
            .great => .clank_heavy,
            .saber => .sizzle_hit,
        });''','''        const damage = s.damage + combat.robot_bonus(self.player.fighter());
        self.hit_robot(i, damage, self.ear(), switch (self.player.fighter()) {
            .rusty => .clank,
            .great => .clank_heavy,
            .saber => .sizzle_hit,
            .wolf => .rake,
        });''')
rep('''            self.nova_at = mid;
            self.nova_age = 0;
            self.spray(mid, .spark, nova_sparks, 2);''','''            self.nova_at = mid;
            self.nova_age = 0;
            self.nova_howl = false;
            self.spray(mid, .spark, nova_sparks, 2);''')
rep('''            for (self.world.obj_pos, 0..) |p, i| {
                if (self.gone.isSet(i) or !near(.{ p[0] + 8, p[1] + 10 }, mid)) continue;
                _ = self.hit_object(i);
            }
        },
    }
}''','''            for (self.world.obj_pos, 0..) |p, i| {
                if (self.gone.isSet(i) or !near(.{ p[0] + 8, p[1] + 10 }, mid)) continue;
                _ = self.hit_object(i);
            }
        },
        // the howl: robots around stagger back, it costs wolf time
        .howl => {
            self.nova_at = mid;
            self.nova_age = 0;
            self.nova_howl = true;
            self.sounds.insert(.howl);
            self.shake = shake_ticks;
            self.wolf_time = @max(0, self.wolf_time - howl_cost);
            const r2 = howl_radius * howl_radius;
            for (0..self.robots.n) |i| {
                const m = self.robots.middle(i);
                const dx = m[0] - mid[0];
                const dy = m[1] - mid[1];
                if (!self.robots.alive(i) or dx * dx + dy * dy >= r2) continue;
                _ = self.robots.hit(i, mid, 0);
            }
        },
    }
}

// wolf time drains while a wolf (not while the change plays), refills while human
fn wolf_gauge(self: *Game) void {
    if (self.player.mode == .morph) return;
    if (self.player.wolf) {
        self.wolf_time = @max(0, self.wolf_time - 1);
    } else {
        self.wolf_time = @min(wolf_max, self.wolf_time + wolf_refill);
    }
}''')
rep('''    for (std.enums.values(Player.Weapon), want) |w, snd| {''','''    for (std.enums.values(Player.Weapon)[0..combat.weapons], want) |w, snd| {''')
# respawn: back to human
rep('''        const w = self.player.weapon;
        self.player = .init(self.world.spawn);
        self.player.weapon = w;
        self.health = max_health;
        self.mana = combat.max_mana;''','''        const w = self.player.weapon;
        self.player = .init(self.world.spawn);
        self.player.weapon = w;
        self.health = max_health;
        self.mana = combat.max_mana;
        self.wolf_time = wolf_max;''')
open(p,'w').write(s)
print('game ok')
