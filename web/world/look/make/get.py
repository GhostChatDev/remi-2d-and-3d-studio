"""Fetches everything the look trial takes from outside: surfaces, skies and models of polyhaven.com, all CC0.
   python3 make/get.py   (about 400 MB into raw/, nothing of it goes into the game as it is)"""
import json, os, subprocess
from concurrent.futures import ThreadPoolExecutor
AGENT = "Mozilla/5.0 (compatible; asset-fetch)"; API = "https://api.polyhaven.com/files/"
SURFACES = """church_bricks_02 brick_wall_09 brick_wall_10 brick_wall_11 concrete_wall_008 painted_plaster_wall green_metal_rust
 painted_metal_shutter weathered_planks bark_brown_02 asphalt_04 asphalt_02 concrete_pavement large_sandstone_blocks_01""".split()
SKIES = "kloofendal_48d_partly_cloudy_puresky belfast_sunset_puresky".split()
STREET = """fire_hydrant trashbag utility_box_01 utility_box_02 metal_trash_can planter_box_01 
 outdoor_table_chair_set_01 cardboard_box_01 water_manhole_cover standing_chalkboard_01 lifebuoy wooden_crate_02 potted_plant_04""".split()
ROOMS = """CashRegister_01 hanging_industrial_lamp bar_chair_round_01 metal_stool_01
 round_wooden_table_01 tea_set_01 wooden_bowl_02 brass_pot_01 plastic_crate_02 wicker_basket_01 wicker_basket_02 plastic_monobloc_chair_01
 multi_cleaner_5_litre bleach_bottle Ukulele_01 Television_01 television_02 boombox Camera_01 cassette_player vintage_suitcase mantel_clock_01
 ClassicConsole_01 football vintage_radio_transceiver alarm_clock_01 fancy_picture_frame_01 croissant carrot_cake strawberry_chocolate_cake
 hamburger_buns CheeseBox_01 book_encyclopedia_set_01 modern_arm_chair_01 Sofa_01 ArmChair_01 Chandelier_03
 potted_plant_01 CoffeeTable_01 vintage_grandfather_clock_01 wall_clock hanging_picture_frame_01 
 wine_bottles_01 vintage_microwave desk_lamp_arm_01 """.split()
def curl(url, to=None):
    if to is None: return subprocess.run(["curl", "-sf", "-m", "60", "-A", AGENT, url], capture_output=True).stdout
    os.makedirs(os.path.dirname(to), exist_ok=True)
    if os.path.exists(to) and os.path.getsize(to): return True
    ok = subprocess.run(["curl", "-sf", "-m", "120", "-A", AGENT, url, "-o", to]).returncode == 0
    if not ok and os.path.exists(to): os.remove(to)
    return ok
def surface(n):
    d = json.loads(curl(API + n)); d.setdefault("Diffuse", d[next(k for k in d if "diff" in k.lower() or "col" in k.lower())]) if "Diffuse" not in d else None; return [curl(d[k]["1k"]["jpg"]["url"], f"raw/surfaces/{n}_{s}.jpg") for k, s in (("Diffuse", "d"), ("nor_gl", "n"), ("arm", "r"))]
def model(n):
    d = json.loads(curl(API + n))["gltf"]["1k"]["gltf"]
    return [curl(d["url"], f"raw/models/{n}/{n}.gltf")] + [curl(v["url"], f"raw/models/{n}/{k}") for k, v in d["include"].items() if ".." not in k]
def sky(n): return [curl(json.loads(curl(API + n))["hdri"]["1k"]["hdr"]["url"], f"raw/skies/{n}.hdr")]
def tried(job):
    f, n = job
    try: return n, all(f(n))
    except Exception as e: return n, repr(e)[:80]
if __name__ == "__main__":
    jobs = [(surface, n) for n in SURFACES] + [(sky, n) for n in SKIES] + [(model, n) for n in STREET + ROOMS]
    with ThreadPoolExecutor(8) as pool:
        for n, ok in pool.map(tried, jobs):
            if ok is not True: print("not fetched:", n, ok)
    open("raw/.gdignore", "w").close()
