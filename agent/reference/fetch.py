#!/usr/bin/env python3
# study-only reference sheets (agent/reference/README.txt) from nes-snes-sprites.com: no
# robots.txt rules there (checked 2026-12-03, 404), the sheets are images on each game
# page (ImagesSheet/*.gif). plain http with an honest client name, 2 s between requests,
# stops at the first 403 / 429. the spriters resource refuses scripts and spritedatabase
# disallows /files/ in its robots.txt: neither is used. never copied into the game.
import os, re, sys, time, urllib.error, urllib.request

site = "https://www.nes-snes-sprites.com/"
here = os.path.dirname(os.path.abspath(__file__))
agent = "rpg-reference-study/1.0 (personal, low rate)"
pause = 2.0

games = [
    ("secret-of-mana", "SecretofMana.html"),
    ("chrono-trigger", "ChronoTrigger.html"),
    ("final-fantasy-6", "FinalFantasyVI.html"),
    ("zelda-link-to-the-past", "LegendofZeldaTheALinktothePast.html"),
    ("mega-man-x", "MegaManX.html"),
    ("mega-man-x2", "MegaManX2.html"),
    ("mega-man-x3", "MegaManX3.html"),
    # 2026-12-05 the user: more real refs; picked by need (3d to sprite, comic animals and cats,
    # scary beasts, top down worlds and trees, old tech)
    ("donkey-kong-country", "DonkeyKongCountry.html"),
    ("donkey-kong-country-2", "DonkeyKongCountry2DiddysKongQuest.html"),
    ("killer-instinct", "KillerInstinct.html"),
    ("chester-cheetah", "ChesterCheetahTooCooltoFool.html"),
    ("lion-king", "LionKingThe.html"),
    ("brutal-paws-of-fury", "BrutalPawsofFury.html"),
    ("swat-kats", "SWATKatsTheRadicalSquadron.html"),
    ("tiny-toon-adventures", "TinyToonAdventuresBusterBustsLoose.html"),
    ("taz-mania", "TazMania.html"),
    ("animaniacs", "Animaniacs.html"),
    ("earthbound", "EarthBound.html"),
    ("super-mario-rpg", "SuperMarioRPGLegendoftheSevenStars.html"),
    ("kirby-super-star", "KirbySuperStar.html"),
    ("goemon-2", "GanbareGoemon2KiteretsuShougunMagginesu.html"),
    ("pocky-rocky", "PockyRocky.html"),
    ("demons-crest", "DemonsCrest.html"),
    ("super-ghouls-n-ghosts", "SuperGhoulsNGhosts.html"),
    ("nosferatu", "Nosferatu.html"),
    ("zombies-ate-my-neighbors", "ZombiesAteMyNeighbors.html"),
    ("evo-search-for-eden", "EVOSearchforEden.html"),
    ("terranigma", "Terranigma.html"),
    ("illusion-of-gaia", "IllusionofGaia.html"),
    ("breath-of-fire-2", "BreathofFireII.html"),
    ("final-fantasy-4", "FinalFantasyIV.html"),
    ("final-fantasy-5", "FinalFantasyV.html"),
    ("romancing-saga-3", "RomancingSaGa3.html"),
    ("ogre-battle", "OgreBattleTheMarchoftheBlackQueen.html"),
    ("super-metroid", "SuperMetroid.html"),
    ("metal-warriors", "MetalWarriors.html"),
]


class Refused(Exception):
    pass


def get(url):
    time.sleep(pause)
    req = urllib.request.Request(url, headers={"User-Agent": agent})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        if e.code in (403, 429):
            raise Refused(f"{e.code} on {url}")
        print(f"  skip {url}: {e.code}")
        return None


def sheets_of(html):
    return sorted(set(re.findall(r'ImagesSheet/[^"\')\s]+\.(?:gif|png)', html, re.I)))


def save(dest, srcs):
    os.makedirs(dest, exist_ok=True)
    for src in srcs:
        path = os.path.join(dest, os.path.basename(src))
        if os.path.exists(path):
            continue
        img = get(site + src)
        if img:
            with open(path, "wb") as f:
                f.write(img)
            print(f"  {os.path.relpath(path, here)}")


def main():
    only = set(sys.argv[1:])
    for folder, page in games:
        if only and folder not in only:
            continue
        print(f"{folder}:")
        body = get(site + page)
        if not body:
            continue
        html = body.decode("latin-1")
        dest = os.path.join(here, folder)
        srcs = sheets_of(html)
        if srcs:
            save(dest, srcs)
            continue
        # a hub page: one sub page per set (main characters, enemies, bosses, ...)
        stem = page[:-len(".html")]
        subs = sorted(set(re.findall(rf'href="({re.escape(stem)}[A-Za-z0-9]+\.html)"', html)))
        if not subs:
            print("  no sheets and no set pages found")
        for sub in subs:
            body = get(site + sub)
            if body:
                save(os.path.join(dest, sub[len(stem):-len(".html")].lower()),
                     sheets_of(body.decode("latin-1")))


if __name__ == "__main__":
    try:
        main()
    except Refused as e:
        print(f"stopped: the site refused ({e}); no retry, no way around it")
        sys.exit(1)
