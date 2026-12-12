"""Bundles the game's model code with a fake Roblox API so it runs in the plain `luau` CLI.

    python3 tools/preview/bundle.py > /tmp/preview.luau && luau /tmp/preview.luau > parts.txt
"""
import re, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[2]
mods = {
    "Config": "src/shared/Config.luau", "Format": "src/shared/Format.luau",
    "TycoonData": "src/shared/TycoonData.luau", "GearData": "src/shared/GearData.luau",
    "Models": "src/shared/Models.luau", "PlotBuilder": "src/server/PlotBuilder.luau",
    "WorldBuilder": "src/server/WorldBuilder.luau",
}
out = [(root / "tools/preview/prelude.luau").read_text()]
out.append("local __mods, __cache = {}, {}\nlocal function __req(n) if __cache[n] == nil then __cache[n] = __mods[n]() end return __cache[n] end")
for name, path in mods.items():
    src = (root / path).read_text()
    src = re.sub(r"require\((.+)\.(\w+)\)", r'__req("\2")', src)
    src = src.replace("export type", "type")
    out.append(f"__mods[{name!r}] = function()\n{src}\nend")
out.append((root / "tools/preview/driver.luau").read_text())
sys.stdout.write("\n".join(out))
