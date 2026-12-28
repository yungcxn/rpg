//! the buster's light as drawn on its way and in a foe: its trail, its bodies one by one

const Air = @import("Air.zig");
const tile_px = @import("engine:shader/layout.zig").tile_px;
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const globe = @import("../../../../art/form/cyborg/buster/globe.zig");
const landing = @import("../../../../art/form/cyborg/buster/landing.zig");
const little_world = @import("../../../../art/form/cyborg/buster/little_world.zig");
const Worlds = @import("../../../../system/weapon/Buster/Worlds.zig");
const buster_gun = @import("gun.zig");

const frame_ticks = Air.frame_ticks;
const shot_most = 420;
const small_most = 120;
const spent_most = 300;
/// px up his way a shot still hangs over him
const by_him = 24;
/// half as wide as a small foe
const half_a_foe = 9;
/// from a foe's feet up to its middle
const middle = 8;

pub fn add(air: Air) void {
    for (&air.buster.worlds.list) |*world| if (world.phase != .none) draw(air, world);
}

fn draw(air: Air, world: *const Worlds.World) void {
    const tick = air.game.tick;
    const stage: usize = world.stage;
    const at = buster_gun.flies(world.at, world.dir, world.way, world.stage);
    const to = air.both(at, world.dir);
    const line: f64 = world.at[1];
    const since_born = (tick - world.born) / frame_ticks;
    leaves(air, world, since_born);
    if (world.passed) if (cyborg_ink.since(tick, world.through)) |ticks| {
        const age = ticks / frame_ticks;
        // while it stands in the foe, and the grit it throws back
        if (age < 12) hit(air, world, world.through_at, age, false);
    };
    switch (world.phase) {
        .none, .passes => {},
        .flies => {
            little_world.fly(to, .{
                .at = at,
                .far = world.way,
                .speed = world.speed() * frame_ticks,
                .stage = stage,
                .t = world.clock / frame_ticks,
            });
            // over the light that still stands round him as it leaves
            const near = world.dir == .up and world.way < by_him;
            const own = Air.over_foes(line);
            air.pay(if (near) @max(own, air.feet_key + Air.over) else own, shot_most);
        },
        .lands => {
            const age = world.age / frame_ticks;
            hit(air, world, world.at, age, true);
            grass(air, world, age -| landing.pressed);
        },
        .spent => {
            const age = world.age / frame_ticks;
            if (world.walled and stage > 0) landing.walled(to, at, .{
                .age = age,
                .stage = stage,
                .t = world.clock / frame_ticks,
            }) else landing.spent(to, at, age, stage);
            // before a trunk whose foot stands lower than its own ground
            const before: f64 = if (world.walled) tile_px else 0;
            air.pay(Air.over_foes(line + before), spent_most);
            grass(air, world, age);
        },
    }
}

// the collar at the muzzle, the ruts his heels leave
fn leaves(air: Air, world: *const Worlds.World, age: usize) void {
    const from = buster_gun.flies(world.from, world.dir, 0, world.stage);
    if (age <= 6 and air.shown) {
        little_world.birth(air.both(from, world.dir), from, world.stage, age);
        air.pay(Air.over_foes(world.from[1]), small_most);
    }
    if (world.stage < 3 or age < 3 or age > 24) return;
    const back = Worlds.from_feet[world.stage] + 4;
    const ahead = world.dir.ahead();
    const heel = [2]f64{ world.from[0] - back * ahead[0], world.from[1] - back * ahead[1] };
    const to = Air.pens(air.pen(), heel, world.dir);
    const along = if (Air.is_side(world.dir)) to.pen else to.way;
    little_world.skid(along, to.pen, heel, age, world.stage);
    air.pay(Air.on_grass(heel[1]), small_most);
}

fn hit(
    air: Air,
    world: *const Worlds.World,
    ground: [2]f32,
    age: usize,
    last: bool,
) void {
    const at = buster_gun.flies(ground, world.dir, world.way, world.stage);
    const to = air.both(at, world.dir);
    const r = globe.radius[world.stage];
    const met = if (last) world.foe_at else world.foe_through_at;
    const foe: [2]f64 = if (met) |spot| .{ spot[0], spot[1] - middle } else .{
        at[0] + world.dir.ahead()[0] * (r + half_a_foe),
        at[1] + world.dir.ahead()[1] * (r + half_a_foe),
    };
    const in = Air.own(at, world.dir, foe);
    const deep = half_a_foe - 4;
    landing.hit(to, .{
        .at = at,
        .core = if (Air.is_side(world.dir))
            .{ in[0] - deep, at[1] }
        else
            .{ in[0], in[1] - deep * to.ahead[1] },
        .foe = in,
        .stage = world.stage,
        .age = age,
        .t = world.clock / frame_ticks,
        .last = last,
    });
    const line: f64 = if (met) |spot| @max(spot[1], ground[1]) else ground[1];
    air.pay(Air.over_foes(line), shot_most);
}

fn grass(air: Air, world: *const Worlds.World, age: usize) void {
    if (world.stage < 3) return;
    const floor: f64 = if (world.foe_at) |spot| spot[1] else world.at[1];
    const to = Air.pens(air.pen(), .{ world.at[0], floor }, world.dir);
    landing.behind(to.way, world.at[0], floor, world.stage, age);
    air.pay(Air.on_grass(floor), small_most);
}
