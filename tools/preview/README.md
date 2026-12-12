# Model previews

Renders pictures of the models straight from the game code, without Roblox Studio.

1. `python3 tools/preview/bundle.py > /tmp/preview.luau && luau /tmp/preview.luau > /tmp/parts.txt`
2. Turn `/tmp/parts.txt` into `parts.json` (one array of parts per `@@label@@`), put it next to
   `index.html` with `three.module.min.js` copied in as `three.js`.
3. `node shot.js armor gear pack floor1 floor3 full world hub` (needs Playwright).
