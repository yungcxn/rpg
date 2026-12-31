//! every player string in English, the default language (Strings.zig; kb/design/code.txt strings)

const Strings = @import("Strings.zig");

/// what -Dlang names it by
pub const code = "en";

pub const strings: Strings = .{
    .item_texts = .init(.{
        .lantern = .{
            .name = "Lantern",
            .about = "Lights the dark.",
        },
        .apple = .{
            .name = "Apple",
            .about = "Heals a heart.",
        },
        .soda = .{
            .name = "Soda",
            .about = "Heals half a heart.",
        },
        .moon_ring = .{
            .name = "Moon-ring",
            .about = "Worn: change into the wolf.",
        },
        .plated_ring = .{
            .name = "Plated-ring",
            .about = "Worn: change into the cyborg.",
        },
        .blood_ring = .{
            .name = "Blood-ring",
            .about = "Worn: change into the vampire.",
        },
        .salt_ring = .{
            .name = "Salt-ring",
            .about = "Worn: change into the pirate.",
        },
        .star_ring = .{
            .name = "Star-ring",
            .about = "Worn: change into the alien.",
        },
        .thorn_ring = .{
            .name = "Thorn-ring",
            .about = "Worn: change into the zombie.",
        },
        .dusk_ring = .{
            .name = "Dusk-ring",
            .about = "Worn: change into the dragon.",
        },
        .thunder_scroll = .{
            .name = "A Billion Volt",
            .about = "In hand: forked bolts; hold heavy, a strike.",
        },
        .fire_scroll = .{
            .name = "Back To Ashes",
            .about = "In hand: fire bursts; hold attack, a bomb.",
        },
        .hands_scroll = .{
            .name = "Magic Hand",
            .about = "In hand: a glove slaps; hold heavy, it counts.",
        },
        .scare_em = .{
            .name = "Scare 'em",
            .about = "A flare: lights a spot, scares the night off.",
        },
        .slowheal = .{
            .name = "Slowheal",
            .about = "Heals three hearts, slowly.",
        },
        .ragebait = .{
            .name = "Ragebait",
            .about = "Machines nearby swing at it.",
        },
    }),
    .bag = .{
        .tab = "Bag",
        .left_hand = "Left hand",
        .right_hand = "Right hand",
        .blades = .{
            .hedgecutter = "Sword",
            .bridgebreaker = "Greatsword",
            .glowy = "Glowy",
            .moon = "Moon sword",
            .fallow = "Fallow",
            .dreck = "Dreck",
            .reach = "Shepherd's Reach",
            .shears = "Shears",
            .boulderhead = "Boulderhead",
            .wellchain = "Well Chain",
            .kittygun = "Kittygun",
            .ebur = "Ebur",
        },
        .left_slot = "Left hand, slot {d}",
        .right_slot = "Right hand, slot {d}",
        .toast = "*+{d}* {s}",
    },
    .card_texts = .init(.{
        .slow_soul = .{
            .name = "Slow Soul",
            .about = "After a roll the afterimage stays 40 ticks and takes the next hit aimed " ++
                "at you. After a finisher it repeats the finisher.",
        },
        .homesick = .{
            .name = "Homesick",
            .name_break = "Home-\nsick",
            .about = "Within 20 ticks of a hit, a roll snaps you back to where you stood 1 s " ++
                "ago and returns the half heart.",
            .catch_line = "You arrive with an empty stamina bar.",
        },
        .still_frame = .{
            .name = "Still Frame",
            .about = "In your own hits' hit stop only you move.",
        },
        .hush_before = .{
            .name = "Hush Before",
            .about = "Cicadas and crickets fall silent a beat before an attack from off screen " ++
                "or behind.",
        },
        .field_mouse = .{
            .name = "Field Mouse",
            .about = "1 s in wheat or reeds and machines lose your track. The first hit out " ++
                "counts as from behind.",
        },
        .billardo = .{
            .name = "Billardo",
            .about = "A body knocked into another passes the knockback on, up to 3 bodies, " ++
                "each taking the collision hit.",
        },
        .dont_stop = .{
            .name = "Don't Stop",
            .about = "An empty stamina bar still starts a move.",
            .catch_line = "It is paid with a quarter heart.",
        },
        .featherweight = .{
            .name = "Featherweight",
            .name_break = "Feather\nweight",
            .about = "Knockback taken doubles, but you are untouchable in flight and can roll " ++
                "out at once.",
        },
        .lights_out = .{
            .name = "Lights Out",
            .about = "At night a riposte puts out machine lamps within 48 px for 3 s.",
        },
        .pitcher = .{
            .name = "Pitcher",
            .about = "Thrown pots, rocks and scrap break a poise bar in one hit and fly on.",
        },
        .hand_me_down = .{
            .name = "Hand-me-down",
            .about = "After a weapon swap the first hit carries the old class's specialty.",
        },
        .ring_true = .{
            .name = "Ring True",
            .about = "A clean parry's clang staggers machines within 24 px.",
        },
        .hackles = .{
            .name = "Hackles",
            .about = "No hit cancels the maul. Each hit taken during it adds 1 to it.",
        },
        .nose_for_trouble = .{
            .name = "Nose for Trouble",
            .about = "Near an unfound enhancer or piece the wolf sniffs and turns its head " ++
                "toward it. A direction only.",
        },
        .parasol = .{
            .name = "Parasol",
            .about = "Cloud shadows and tree shade count as night for the vampire.",
        },
        .bank_shot = .{
            .name = "Bank Shot",
            .about = "A cannon shot bounces once off rock and walls, hitting the far face.",
        },
        .short_fuse = .{
            .name = "Short Fuse",
            .about = "Charge levels come 1.5x faster.",
            .catch_line = "A level 5 release costs 0.75 heart.",
        },
        .tinder = .{
            .name = "Tinder",
            .about = "A lantern bash lights the oil a machine bleeds, 2 s of fire.",
        },
        .haki = .{
            .name = "Haki",
            .about = "Your attack's hitbox grows by 1 to 2 px.",
        },
        .afterclap = .{
            .name = "Afterclap",
            .name_break = "After-\nclap",
            .about = "Your hits register late, so several land at once, delayed.",
        },
    }),
    .binder = .{
        .not_here = "Swap at a well or rest",
        .gold_taken = "One gold card at a time",
        .pick_slot = "Pick a slot",
        .empty = "Empty",
        .page = "Page {d} of {d}",
        .worn = "Worn {d} of {d}",
        .pocket = "Pocket {d}",
        .kinds = .init(.{
            .trigger = .{ "Trigger", "trigger" },
            .constant = .{ "Constant", "constant" },
            .field = .{ "Field", "field" },
            .bound = .{ "Bound", "bound" },
            .gold = .{ "Gold", "gold" },
        }),
        .gold = "Gold {s}",
        .fields = .init(.{ .tall_plants = "tall plants", .night = "night" }),
        .bounds = .init(.{
            .blades = "blades",
            .wolf = "wolf",
            .vampire = "vampire",
            .cyborg = "cyborg",
            .lantern = "lantern",
        }),
        .rule_join = ", ",
    },
    .tree = .init(.{
        .blade_root = .{
            .name = "Sharper blade",
            .about = "A charge is full at 32 ticks, not 45.",
        },
        .hedgecutter_rule = .{
            .name = "Hedgecutter burr",
            .about = "Wire slasher, +1 damage. Its burr hooks a foe.",
        },
        .hedgecutter_art = .{
            .name = "Hedge wall",
            .about = "Saw back, +1 damage. Bright chops raise brambles.",
        },
        .bridgebreaker_rule = .{
            .name = "Bridge slam",
            .about = "Truss, +1 damage. Its swing springs back again.",
        },
        .bridgebreaker_art = .{
            .name = "Long collapse",
            .about = "Painted span, +1 damage. Guard breaks last 2x.",
        },
        .glowy_rule = .{
            .name = "Steered flight",
            .about = "Lamp, +1 damage. The stick steers the throw.",
        },
        .glowy_art = .{
            .name = "Burning path",
            .about = "Fire, +1 damage. The throw sets mobs burning.",
        },
        .reach_rule = .{
            .name = "Long rake",
            .about = "Bell crook, +1 damage. The rake reaches 3 tiles.",
        },
        .reach_art = .{
            .name = "Black sheep",
            .about = "Leaf blade, +1 damage. Thrown ones draw the herd.",
        },
        .shears_rule = .{
            .name = "Shears behind",
            .about = "Needle, +1 damage. A roll through hits the back.",
        },
        .shears_art = .{
            .name = "Snap shut",
            .about = "Spring shear, +1 damage. Back hits stun.",
        },
        .boulderhead_rule = .{
            .name = "Boulder shove",
            .about = "Hooped stone, +1 damage. A slam shoves into one.",
        },
        .boulderhead_art = .{
            .name = "Millstone roll",
            .about = "Millstone, +1 damage. The charge rolls the stone.",
        },
        .wellchain_rule = .{
            .name = "Long chain",
            .about = "Grapnel, +1 damage. More reach, pulls off ledges.",
        },
        .wellchain_art = .{
            .name = "Wrecking ball",
            .about = "Crane magnet, +1 damage. Swing a hooked machine.",
        },
        .moon_rule = .{
            .name = "Full mist",
            .about = "Broad stone, +1 damage. The flood slows.",
        },
        .moon_art = .{
            .name = "Moonshot",
            .about = "Pale limb, +1 damage. Slows twice, waves come home.",
        },
        .fallow_rule = .{
            .name = "Creeping blight",
            .about = "Blight edge, +1 damage. Poison 2, the spin 3 turns.",
        },
        .fallow_art = .{
            .name = "Reap and return",
            .about = "Blight glass, +1 damage. Poison 3, spin 4, dash back.",
        },
        .dreck_rule = .{
            .name = "Eaten through",
            .about = "Holed rust, +1 damage. A cut gunks up to 2.",
        },
        .dreck_art = .{
            .name = "Rot to the stub",
            .about = "Rotten stub, +1 damage. A cut gunks up to 3.",
        },
        .kittygun_rule = .{
            .name = "Hair trigger",
            .about = "Ginger cat, +1 damage. Longer bursts, a wider pull.",
        },
        .kittygun_art = .{
            .name = "Parting shot",
            .about = "Kitten, +1 damage. Bursts end in a heavy round.",
        },
        .ebur_rule = .{
            .name = "Drawn wide",
            .about = "Veined ivory, +1 damage. Wider fans, heavies slow.",
        },
        .ebur_art = .{
            .name = "Loosed light",
            .about = "Bow of light, +1 damage. Every arrow slows.",
        },
        .body_root = .{
            .name = "Second breath",
            .about = "Stamina comes back after 24 ticks, not 40.",
        },
        .body_a1 = .{
            .name = "Tumble",
            .about = "A second roll in the last 6 ticks, half the cost.",
        },
        .body_a2 = .{
            .name = "Long stride",
            .about = "A sprint attack after 10 ticks of running.",
        },
        .body_b1 = .{
            .name = "Turn the blow",
            .about = "A clean parry refills 8 stamina.",
        },
        .body_b2 = .{
            .name = "Sure foot",
            .about = "Half knockback, no flinch from a half heart hit.",
        },
        .body_tip = .{
            .name = "Hang on",
            .about = "A killing hit leaves half a heart, once a rest.",
        },
        .signal_root = .{
            .name = "Static",
            .about = "A clean parry gives 5 mana.",
        },
        .signal_a1 = .{
            .name = "Arc",
            .about = "A bolt jumps once to a machine within 40 px.",
        },
        .signal_a2 = .{
            .name = "Twin bolt",
            .about = "One press, a double cast.",
        },
        .signal_b1 = .{
            .name = "Ground",
            .about = "The nova shoves 16 px and chips 2 poise.",
        },
        .signal_b2 = .{
            .name = "Feedback",
            .about = "A parried lunge sends a free bolt back.",
        },
        .signal_tip = .{
            .name = "Overload",
            .about = "A full bar empties into a double nova.",
        },
        .hands_root = .{
            .name = "Quick bite",
            .about = "A use takes 26 ticks, not 40.",
        },
        .hands_a1 = .{
            .name = "Walk and eat",
            .about = "Full walk speed while using an item.",
        },
        .hands_a2 = .{
            .name = "Second helping",
            .about = "Every heal item gives half a heart more.",
        },
        .hands_b1 = .{
            .name = "Belt lantern",
            .about = "The lantern at the belt with a blade in hand.",
        },
        .hands_b2 = .{
            .name = "Forager",
            .about = "Cut bushes drop food 1 in 2, not 1 in 4.",
        },
        .hands_tip = .{
            .name = "Quick hands",
            .about = "A use cancels a move's recovery like a roll.",
        },
        .change_fast = .{
            .name = "Quick change",
            .about = "The change takes 24 ticks and shoves robots.",
        },
        .change_kept = .{
            .name = "Kept form",
            .about = "The shared bar refills in 90 s.",
        },
        .chassis_2 = .{
            .name = "Chassis 2 of 3",
            .about = "One exhaust, a hotter furnace: three rockets.",
        },
        .chassis_3 = .{
            .name = "Chassis 3 of 3",
            .about = "Two exhausts, fire in the chest: five rockets.",
        },
        .saber_2 = .{
            .name = "Saber 2 of 3",
            .about = "Blue to red: more bites, splinters off the blade.",
        },
        .saber_3 = .{
            .name = "Saber 3 of 3",
            .about = "Green, the widest: a last blow hammered down.",
        },
        .buster_2 = .{
            .name = "Buster 2 of 3",
            .about = "Three stages of charge, two rings to throw.",
        },
        .buster_3 = .{
            .name = "Buster 3 of 3",
            .about = "All five stages of charge, three rings.",
        },
        .punch_2 = .{
            .name = "Punch 2 of 3",
            .about = "Three stages of charge, two seconds of breath.",
        },
        .punch_3 = .{
            .name = "Punch 3 of 3",
            .about = "All five stages, three seconds of breath.",
        },
        .staff_2 = .{
            .name = "Staff 2 of 3",
            .about = "Four leaps before the slam, a tip that burns.",
        },
        .staff_3 = .{
            .name = "Staff 3 of 3",
            .about = "Five leaps, and the fire jumps to a second foe.",
        },
        .fangs_2 = .{
            .name = "Fangs 2 of 3",
            .about = "Swing a towed enemy into others to string them.",
        },
        .fangs_3 = .{
            .name = "Fangs 3 of 3",
            .about = "Two fangs, two enemies, clapped together.",
        },
        .iron_2 = .{
            .name = "Hot iron 2 of 3",
            .about = "The core glows two steps hot.",
        },
        .iron_3 = .{
            .name = "Hot iron 3 of 3",
            .about = "The core glows three steps hot, up to white.",
        },
        .wheel_2 = .{
            .name = "Wheel 2 of 3",
            .about = "Goes through two enemies a call, drags two.",
        },
        .wheel_3 = .{
            .name = "Wheel 3 of 3",
            .about = "Splits behind each enemy and claps shut.",
        },
        .umbrella_2 = .{
            .name = "Umbrella 2 of 3",
            .about = "Longer stabs, holds three drops.",
        },
        .umbrella_3 = .{
            .name = "Umbrella 3 of 3",
            .about = "The longest stabs, five drops melt into one.",
        },
        .thrower_2 = .{
            .name = "Thrower 2 of 3",
            .about = "A tower of three, the third blow throws on.",
        },
        .thrower_3 = .{
            .name = "Thrower 3 of 3",
            .about = "A tower of four, two enemies thrown at once.",
        },
        .pipe_2 = .{
            .name = "Glass pipe 2 of 3",
            .about = "A longer whip, the bubble rolls enemies along.",
        },
        .pipe_3 = .{
            .name = "Glass pipe 3 of 3",
            .about = "Three bubbles, each struck into the last.",
        },
        .drill_2 = .{
            .name = "Drill 2 of 3",
            .about = "The last thrust flies, two stacks of spin.",
        },
        .drill_3 = .{
            .name = "Drill 3 of 3",
            .about = "Flies further and leaves a cutting blade.",
        },
        .fork_2 = .{
            .name = "Tuning fork 2 of 3",
            .about = "Torn plates hang, the next blow bats them on.",
        },
        .fork_3 = .{
            .name = "Tuning fork 3 of 3",
            .about = "The string runs through a whole row of enemies.",
        },
        .red_eyes = .{
            .name = "Red eyes",
            .about = "Red eyes with a faint glow behind the head.",
        },
        .vampire_drain = .{
            .name = "Slash&Drink 2 of 3",
            .about = "Walk while you drain, both hands, further.",
        },
        .drain_3 = .{
            .name = "Slash&Drink 3 of 3",
            .about = "The grip: let a long drain go, wounds burst.",
        },
        .swarm_2 = .{
            .name = "Batcall 2 of 3",
            .about = "Two bats that hop on, a wide cloud that heals.",
        },
        .swarm_3 = .{
            .name = "Batcall 3 of 3",
            .about = "Three bats, three hops, a cloud that throws.",
        },
        .vein_2 = .{
            .name = "Veinleash 2 of 3",
            .about = "A longer lash, and the veins pump harder.",
        },
        .vein_3 = .{
            .name = "Veinleash 3 of 3",
            .about = "Held to full, the reel veins all around you.",
        },
        .shadow_2 = .{
            .name = "Shadow 2 of 3",
            .about = "The wings throw a broken crescent, further.",
        },
        .shadow_3 = .{
            .name = "Shadow 3 of 3",
            .about = "Held to full, dive and leap out as the beast.",
        },
        .forge_2 = .{
            .name = "Bloodslash 2 of 3",
            .about = "A longer sword, and a storm while you tap on.",
        },
        .forge_3 = .{
            .name = "Bloodslash 3 of 3",
            .about = "The longest sword, a whirl that shoots blades.",
        },
        .coat_2 = .{
            .name = "Vampire coat 2 of 3",
            .about = "A wide coat: holds 4 blood, heals and lasts more.",
        },
        .coat_3 = .{
            .name = "Vampire coat 3 of 3",
            .about = "The great cape: holds 5 blood, heals and lasts more.",
        },
        .scariness_2 = .{
            .name = "Scariness 2 of 3",
            .about = "A scarier body that stays the wolf longer.",
        },
        .scariness_3 = .{
            .name = "Scariness 3 of 3",
            .about = "Longer still. Who sees him kill freezes in fear.",
        },
        .claws_2 = .{
            .name = "Claws 2 of 3",
            .about = "Claws that slow, a high fall kills small enemies.",
        },
        .claws_3 = .{
            .name = "Claws 3 of 3",
            .about = "The longest claws: slower enemies, a deeper tear.",
        },
        .night_2 = .{
            .name = "Night 2 of 3",
            .about = "A longer night on the claws, gathered twice.",
        },
        .night_3 = .{
            .name = "Night 3 of 3",
            .about = "Both arms are night, gathered three times.",
        },
        .jaw_2 = .{
            .name = "Iron jaw 2 of 3",
            .about = "Three notches, a wound leap kills a small enemy.",
        },
        .jaw_3 = .{
            .name = "Iron jaw 3 of 3",
            .about = "The widest jaw, a leap that kills small enemies.",
        },
        .tree_2 = .{
            .name = "Tree 2 of 3",
            .about = "Holds two lumps, and loaded its fall crushes.",
        },
        .tree_3 = .{
            .name = "Tree 3 of 3",
            .about = "Holds three lumps, roots grab beyond the crown.",
        },
        .bone_2 = .{
            .name = "Bone 2 of 3",
            .about = "A longer bone. Ribs rise too, the arm drags down.",
        },
        .bone_3 = .{
            .name = "Bone 3 of 3",
            .about = "The longest bone. Hand, ribs and brow, three tugs.",
        },
        .howl_2 = .{
            .name = "Howl 2 of 3",
            .about = "Three breaths, a toss, and a howl you steer.",
        },
        .howl_3 = .{
            .name = "Howl 3 of 3",
            .about = "He rides a full howl, a long one ends in a blast.",
        },
        .ring_2 = .{
            .name = "Pack 2 of 3",
            .about = "Three wolves, and a ring that kills small enemies.",
        },
        .ring_3 = .{
            .name = "Pack 3 of 3",
            .about = "Seven wolves, a tighter ring, fewer bites kill.",
        },
        .flag_2 = .{
            .name = "The Colours 2 of 3",
            .about = "One more blow, two stages, and boarders rise.",
        },
        .flag_3 = .{
            .name = "The Colours 3 of 3",
            .about = "The last blow, three stages, and officers rise.",
        },
        .gun_2 = .{
            .name = "Load and Ram 2 of 3",
            .about = "Room for two loads, and a wider leap.",
        },
        .gun_3 = .{
            .name = "Load and Ram 3 of 3",
            .about = "Room for three loads, and the widest leap.",
        },
        .anchor_2 = .{
            .name = "Dropped Anchor 2 of 3",
            .about = "Two stages, and it is caught again in the air.",
        },
        .anchor_3 = .{
            .name = "Dropped Anchor 3 of 3",
            .about = "Three stages, and a wave runs on from the blow.",
        },
        .cutlass_2 = .{
            .name = "Paid in Gold 2 of 3",
            .about = "Meets two in a row, and one behind you.",
        },
        .cutlass_3 = .{
            .name = "Paid in Gold 3 of 3",
            .about = "Meets three in a row with the longest blade.",
        },
        .captain_2 = .{
            .name = "All Hands 2 of 3",
            .about = "The ship stays for a second salvo.",
        },
        .captain_3 = .{
            .name = "All Hands 3 of 3",
            .about = "A third salvo, and a comet for whoever is held.",
        },
        .thorn_2 = .{
            .name = "Blackthorn 2 of 3",
            .about = "It blooms on him: three crows, one chain he drags.",
        },
        .thorn_3 = .{
            .name = "Blackthorn 3 of 3",
            .about = "In full bloom: five crows, his lurch throws the big.",
        },
        .sword_2 = .{
            .name = "Driven Through 2 of 3",
            .about = "Blows drive it out four steps, two stages held.",
        },
        .sword_3 = .{
            .name = "Driven Through 3 of 3",
            .about = "Five steps, three stages, and it takes three along.",
        },
        .door_2 = .{
            .name = "Between Us 2 of 3",
            .about = "A wider door, dropped from two stages.",
        },
        .door_3 = .{
            .name = "Between Us 3 of 3",
            .about = "The widest, and it burns: three stages.",
        },
        .shovel_2 = .{
            .name = "The Load 2 of 3",
            .about = "A longer reach, two stages for a bigger hill.",
        },
        .shovel_3 = .{
            .name = "The Load 3 of 3",
            .about = "The longest reach, three stages, the highest hill.",
        },
        .telly_2 = .{
            .name = "On its Cable 2 of 3",
            .about = "A bigger set, two stages, two faces jump out of it.",
        },
        .telly_3 = .{
            .name = "On its Cable 3 of 3",
            .about = "The biggest: three stages, three faces jump out.",
        },
        .arm_2 = .{
            .name = "It Holds On 2 of 3",
            .about = "It climbs higher, the smash throws who is near.",
        },
        .arm_3 = .{
            .name = "It Holds On 3 of 3",
            .about = "Smashes twice, and throws from further round.",
        },
        .irons_2 = .{
            .name = "It Keeps Coming 2 of 3",
            .about = "A heavier iron, every blow of it harder.",
        },
        .irons_3 = .{
            .name = "It Keeps Coming 3 of 3",
            .about = "A wall of a prison, dragged. The hardest of all.",
        },
        .gallows_2 = .{
            .name = "On the Rope 2 of 3",
            .about = "Room for two, and the dead one runs out twice.",
        },
        .gallows_3 = .{
            .name = "On the Rope 3 of 3",
            .about = "Room for three, and three runs of the dead one.",
        },
        .candelabra_2 = .{
            .name = "Burning Down 2 of 3",
            .about = "Two burns a blow, and it draws at three.",
        },
        .candelabra_3 = .{
            .name = "Burning Down 3 of 3",
            .about = "Three burns a blow, and it draws at four.",
        },
        .plough_2 = .{
            .name = "Turned Under 2 of 3",
            .about = "Furrows stay longer, and the wheat stuns longer.",
        },
        .plough_3 = .{
            .name = "Turned Under 3 of 3",
            .about = "A wider furrow, three stages, but a heavy pull.",
        },
        .casket_2 = .{
            .name = "The Nails 2 of 3",
            .about = "Three bites, and two stacks of fear.",
        },
        .casket_3 = .{
            .name = "The Nails 3 of 3",
            .about = "Four bites, and three stacks of fear.",
        },
    }),
    .tree_menu = .{
        .branches = .init(.{
            .blade = "Blade",
            .body = "Body",
            .signal = "Signal",
            .hands = "Hands",
            .forms = "Forms",
            .cyborg = "Cyborg",
            .vampire = "Vampire",
            .wolf = "Werewolf",
            .pirate = "Pirate",
            .zombie = "Zombie",
        }),
        .tools = .init(.{
            .overdrive_punch = "Overdrive punch",
            .beam_saber = "Beam saber",
            .bat_swarm = "Batcall",
            .vein_leash = "Veinleash",
            .abyss_shadow = "Shadow",
            .blood_forge = "Bloodslash",
        }),
        .unknown = "Unknown",
        .count = "{s} {d} of {d}",
        .at_level = ", level {d}",
        .raises = ", to level {d}",
        .enhancers = "{d} x",
        .needs_one = "Needs {s} first",
        .needs_two = "Needs {s} or {s} first",
        .find_tool = "Find the {s} first",
        .find_its_ring = "Find its ring first",
        .find_a_ring = "Find a ring first",
        .not_yet = "Not yet",
        .more_enhancers = .{ "Needs {d} more enhancer", "Needs {d} more enhancers" },
    },
    .sets = .init(.{
        .slash_drink = "Slash&Drink",
        .batcall = "Batcall",
        .veinleash = "Veinleash",
        .shadow = "Shadow",
        .bloodslash = "Bloodslash",
    }),
    .hats = .init(.{
        .tricorn = "The Colours",
        .bicorn = "Load and Ram",
        .navy = "Dropped Anchor",
        .feather = "Paid in Gold",
        .scarf = "All Hands",
    }),
    .arms = .init(.{
        .saber = "Saber",
        .buster = "Buster",
        .punch = "Fist",
        .staff = "Staff",
        .fangs = "Fangs",
        .iron = "Hot Iron",
        .wheel = "Wheel",
        .umbrella = "Umbrella",
        .thrower = "Thrower",
        .pipe = "Glass Pipe",
        .drill = "Drill",
        .fork = "Tuning Fork",
    }),
    .signs = .init(.{
        .east_road = .{
            .who = "Sign",
            .said = &.{"*East:* the old road and the pond. *West:* wrecks from the old days."},
        },
        .live_cable = .{
            .who = "Sign",
            .said = &.{"*Danger!* Live cable. The power came back, the linemen did _not._"},
        },
        .thorns = .{
            .who = "Sign",
            .said = &.{"The thorns guard what the farmer hid. _Mind your step._"},
        },
        .dish = .{ .who = "Dish", .said = &.{
            "A dish fell from the sky long ago. At night it still listens to _something_ up " ++
                "there. The engineers called it the big ear. They aimed it at the dark and " ++
                "waited for an answer. Nobody wrote down what came back, and the last of them " ++
                "left the lights on and never returned.",
        } },
        .well = .{ .who = "Well", .said = &.{"Cool water. You feel better."} },
    }),
    .replies = .init(.{
        .princess = .init(.{
            .human = .{ .who = "Princess", .said = &.{"Hey, how are _you_?"} },
            .wolf = .{ .who = "Princess", .said = &.{
                "I'd know those eyes anywhere. Stay right there, please. You smell like a " ++
                    "_wet dog._",
            } },
            .cyborg = .{ .who = "Princess", .said = &.{
                "Not today, thank you. And tell the peddler that kettle _leaked._",
            } },
            .vampire = .{ .who = "Princess", .said = &.{
                "Whoever you are, _go away._ Honest folk don't come calling with eyes like that.",
            } },
            .pirate = .{ .who = "Princess", .said = &.{
                "Nurse said the drowned captain only comes for liars. I never lied. " ++
                    "_Well._ Once.",
            } },
            .alien = .{ .who = "Princess", .said = &.{
                "You came about the dish, didn't you? It listened for you _so_ long. " ++
                    "Nobody stayed to say hello.",
            } },
            .zombie = .{ .who = "Princess", .said = &.{
                "They told me you were _buried._ Sit down before you fall down. Not on the bed.",
            } },
            .dragon = .{ .who = "Princess", .said = &.{
                "You're supposed to _keep_ me in the tower, you know. Everyone else gets that " ++
                    "part wrong.",
            } },
        }),
        .vending = .init(.{
            .human = .{ .who = "Machine", .said = &.{"*Clunk...* sold out."} },
            .wolf = null,
            .cyborg = .{ .who = "Machine", .said = &.{
                "*Beep.* Restock unit, at last. Every column is _empty._",
            } },
            .vampire = null,
            .pirate = null,
            .alien = null,
            .zombie = null,
            .dragon = null,
        }),
    }),
    .controls = .{
        .tab = "Controls",
        .labels = .init(.{
            .up = "Walk",
            .down = "Walk",
            .left = "Walk",
            .right = "Walk",
            .run = "Run",
            .roll = "Roll",
            .interact = "Use",
            .quit = "Quit",
            .bag = "Bag",
            .attack = "Attack",
            .heavy = "Heavy",
            .parry = "Parry",
            .swap = "Right hand",
            .left_hand = "Left hand",
            .morph = "Change form",
            .menu = "Close",
            .skilltree = "Tree",
            .cards = "Cards",
            .map = "Map",
            .browse_up = "Browse",
            .browse_down = "Browse",
        }),
        .move = "Move",
        .fight = "Fight",
        .bag_lift = "Bag: lift, drop",
        .debug = "Debug",
        .hold = "hold",
        .tap = "tap",
        .shift = "Shift",
        .esc = "Esc",
        .arrows = "Arrows",
    },
    .hints = .init(.{
        .ring = "changes form, again: back",
        .scroll = "takes it: attack casts",
        .cycle = "next of 3 left slots",
        .use = "uses the one in hand",
        .no_ring = "needs a ring in hand",
        .cold_ring = "This ring cannot change you yet",
    }),
};
