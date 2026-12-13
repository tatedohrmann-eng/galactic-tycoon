# Galactic Tycoon

A sci-fi tycoon on a space station floating among the stars. Build a three-floor armor
factory, run conveyor belts full of soldier armor, earn four kinds of money, buy blasters,
fight drones and other players, and Ascend for permanent bonuses.

- **A space station hub** with a hologram planet, under a sky full of stars, a ringed gas
  giant, an ice moon, a nebula and floating asteroids
- **Six floating bases** on asteroids, connected to the hub by glowing bridges. Each player
  gets one automatically, and progress is saved
- **Floor 1, Legion Armor Works:** presses stamp out clone-style soldier armor (helmets,
  chest plates, gauntlets, jump packs). Earns **Credits**
- **Floor 2, Dominion Foundry:** white imperial-style armor. Earns **Dominion Marks**
- **Floor 3, Eclipse Forge:** dark elite armor with glowing red visors. Earns **Eclipse Chits**
- **Voidsteel**, the rare top metal: a tiny chance that any drop is a glowing Voidsteel
  ingot, plus a big pile every time you Ascend
- Classic tycoon buttons: droppers, upgraders (painters, visor fitters), turbo belts, walls
  with windows, lights, an energy shield gate, a drop shuttle, a holo war table, a warlord
  throne, an observatory roof, and a Gravity Lift between floors
- **Ascend (rebirth):** build the Ascension Beacon on floor 3, reset for Voidsteel and +50%
  income forever
- **12 weapons:** 9 blasters bought with in-game money (pistols, carbines, a longrifle, a
  repeater, a scattergun, an explosive heavy), plus 3 Robux items
- **Scrap drones** float around the hub. Shoot them for Credits
- You can't be hurt inside your own base

### Robux store (the money makers)

| Game pass | Price | What it does |
|---|---|---|
| Plasma Sword | 199 | Energy sword melee weapon |
| Rocket Pack | 249 | Hold SPACE in the air to fly |
| Tempest Rotary Cannon | 349 | Six-barrel spinning cannon |
| 2x Income | 149 | Double money forever |
| Hyperdrive Presses | 129 | Droppers work twice as fast |
| Auto Collect | 79 | Money goes straight to your wallet |
| Commander VIP | 199 | +25% income, gold tag, gold sidearm |

| Product | Price | What it does |
|---|---|---|
| Credit Crate / Credit Vault | 25 / 99 | +10K / +75K Credits (x Ascends) |
| Dominion War Chest | 79 | +25K Marks (x Ascends) |
| Eclipse Hoard | 129 | +50K Chits (x Ascends) |
| Voidsteel Ingots / Shipment | 49 / 199 | +10 / +50 Voidsteel |
| Overdrive 3x | 39 | 3x income for 15 minutes, stacks |

The hub has showcase stands for the sword, rocket pack, cannon and 2x Income, plus stands
that open the Armory and the Robux store.

---

## Play it in Studio

**Quick try:** open `GalacticTycoon.rbxlx` (Claude puts a copy in your Downloads folder) in
Studio and press **Play**. While the Robux IDs are `0`, every Robux item is free in Studio so
you can test it.

**Working on the real game (with Rojo):**

1. Install Roblox Studio, VS Code and the Rojo extension (same as your other games).
2. Open this folder in VS Code, `Ctrl+Shift+P` > **Rojo: Open menu** > `default.project.json`.
3. In Studio, create a **Baseplate** place, then **Plugins > Rojo > Connect**, and press Play.

The whole station is built when the game starts, so the place looks empty while editing.

### Important settings before publishing

- **File > Game Settings > Places:** set **Max Players to 6** (one base each).
- **Security:** enable Studio access to API services to test saving in Studio.

## Set up the Robux items

1. On the Creator Dashboard open the game, then **Monetization > Passes**, and create the 7
   passes in the table. Copy each ID into `Config.GamePasses` in `src/shared/Config.luau`.
2. **Monetization > Developer Products:** create the 7 products, copy IDs into `Config.Products`.
3. Publish again. Items with ID `0` stay hidden in the live game.

---

## Where things are

```
src/
  shared/
    Config.luau        money, prices, drop speed, rebirth, Robux IDs
    TycoonData.luau    every base button: what it builds, cost, what it needs first
    GearData.luau      every blaster: damage, fire rate, price and the parts it's made of
    Models.luau        builds armor pieces, blaster tools and the rocket pack from parts
    Format.luau        1500 -> "1.5K"
    Remotes.luau
  server/
    Main.server.luau   starts everything, Robux products, name tags
    WorldBuilder.luau  the space station, sky, planets, hub, bases and bridges
    PlotBuilder.luau   the parts for each button (droppers, belts, walls, decks...)
    PlotService.luau   bases: buying, droppers, belts, vaults, lifts, shield, rebirth
    GearService.luau   blasters, sword, rocket pack, drones, hub stands
    ShopService.luau   Robux passes and products
    DataService.luau   saving
  client/
    Main.client.luau   money bar, buttons, shop, store, Ascend window, messages
    Combat.luau        firing, sword swings, rocket pack flying
```

**Use your own 3D models:** import a model in Studio, put it in `ReplicatedStorage > CustomModels`
and name it `Gear_<id>` (like `Gear_RotaryCannon`), `Armor_<floor>_<piece>` (like `Armor_2_helmet`),
`Voidsteel` or `RocketPack`. The game uses it instead of the built-in block version.

**Add a blaster:** copy a block in `GearData.luau`, change the id, stats, price and parts.
**Add a base button:** copy a line in `TycoonData.luau`.

## Smooth weapon meshes

All 12 weapons have sculpted, high-detail meshes in `meshes/GalacticBlasters.glb`
(made by `tools/gen_meshes.py` from the designs in `tools/blaster_designs.py`).

To turn them on, import the file once in Studio:
1. Home > Import 3D (or File > Import 3D), pick `GalacticBlasters.glb`, then Import.
2. Drag the imported model `GalacticBlasters` into **ReplicatedStorage**.

The game finds `ReplicatedStorage.GalacticBlasters.Gear_<id>` and uses the meshes, adding
the glowing parts and the muzzle itself. Without the import, the block versions are used.
