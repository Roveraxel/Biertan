# HANDOFF (live log; update before finishing and before every push)

## READ THIS FIRST (self-contained rules for every AI; this file is enough)
Project: Godot 4.7.2 game "Biertan" (GDScript, web export). Project root `/Users/alex/Biertan/godot`. More detail, only if you can open them: `.ai/ARCHITECTURE.md`, `.ai/LESSONS.md`, `.ai/AUDIT_2026-11-16.md`.

**Who may edit code:** only Claude (it can compile and run the game). Every other AI writes proposals into `.ai/proposals/` and results into `.ai/`. Do not edit any `.gd`, scene or asset file.

**Proposal and review loop:** (1) You write `.ai/proposals/<name>.md`: goal, files and functions touched, exact code in fenced blocks, what you could not check, first line `Status: proposed`. (2) Claude compiles it and writes `<name>.review.md` with `Verdict: approved / changes needed / rejected` and numbered changes (`file:line: problem: what to change`). (3) You answer with `<name>.v2.md` (then `.v3.md`), changing only what the review lists and saying which point each change answers. Three rounds at most. (4) Claude applies, tests and sets `Status: applied`. Add one line to Recent Changes below at every step.

**Mistakes already made; do not repeat them:**
1. Code you could not compile broke the game (a rejected patch is in `.ai/proposals/`). Never edit code directly.
2. No `:=` on values whose type is not obvious (results of `Dictionary.get()`, `call()`, untyped arrays, properties of base classes such as `Material.albedo_color`). Cast first (`as StandardMaterial3D`) or declare the type.
3. Call helpers where they exist: search for the `func` line first (example: `Level.dist_to_segment`, not a bare `dist_to_segment` inside `WorldBuilder`).
4. No `randf()`, `randi()`, `shuffle()`. Use the level's `rng` (`rng.f()`, `rng.i(n)`) or a `NetRandom`. Do not change seeds that already work.
5. Web performance: no one mesh node per decoration. Collect into a few `Batch` objects per chunk or material and commit once.
6. Ground decals sit at fixed heights (roads 0.012 to 0.014, patches about 0.015 to 0.02); a new flat layer at a near height flickers.
7. Stay inside your task and its files. Do not start work from the Known Issues list on your own.
8. Do not change the signature of an existing function; add a new one.
9. Godot 4 syntax only: `@export`, `@onready`, `signal.connect(callable)`, `await`, `super()`. Every variable, parameter and return gets a type. Typed loops: `for x: float in [..]:`.
10. Report the exact files and lines, and say what you could not check.
12. Take line numbers from the numbered file you are given, never count yourself. 13. Check call sites (grep) before suggesting a type for a parameter (`names` takes a String or an Array).
11. Never use Write on a shared output file (it overwrites everything). Write one small file per item, or append with Edit after reading it.

**Canon:** game year 1521; the baron died unmarried in 1321 ("two hundred years"); sacristy door 1515. Romanian folklore only, from Pamfile, Coman and Cosma (not pop culture, not Adevărul). Tone: dry, warm; Lorena narrates and fondly mocks the hunter.

## Active Feature
Final wedding fight now runs inside the Church on the Hill (`scripts/levels/hillchurch.gd`). Task board is the last section of this file (T1, T2, T4 to T7 open for Gemini; T3 Claude).

(previous)
Narration and story polish for the web playtest; next big item is the final fight as a Meshy-generated level inside the Church on the Hill.

## Last Worked On By
Claude (Claude Code session), 2026-11-16 03:00.

## Recent Changes
- **THE STORY CHANGED (27 Dec, the doc above is the law).** The baron is a strigoi, the Keeper feeds him people and steers him with bags of the baron's grave earth. At Viscri (crypt.gd) the Keeper is wide awake, loses, and LIES that the baron is in his head; the hunter lets him go. In Biertan he "helps" (gives the key to the cellar where Ionuț is, `ion_key`, `_cell`). The hunter must NOT learn the truth before the wedding: no line anywhere may give the Keeper away outright, only hints (Azorel growls, clean boots, he whistles). In hillchurch.gd he comes to wed the baron to the fir tree by force and gives himself away. The baron cannot be killed; if he is married he dies, so he and Joimărița live together unmarried. Vlad and Magda are locked in the marriage prison at night (`bt_vm`). The Solomonar is a miller seen on mushroom stew (gorge.gd, mill in the map).
- **2026-12-27 22:00 (Claude): the whole story doc is now built.** Live since 2026-12-28: `winter1507.gd` (Apold 1507, Mariuca then the hunter, inside the wedding), `tintower.gd` (Lorena's escape, seen from Sighisoara), Azorel's night in `malancrav.gd` (flash_id "dog"), `cloasterf.gd` (the inn, from the Saschiz crossing), `copsa.gd` (Copsa Mare, the dogs and old Toma), Ionut's traces (const BOY in `talk.gd`).
- Biertan, now required on the way: the Keeper's key (`ion_key`), Ionut out of the cellar (`ion_home`), then the baron; at night Vlad and Magda out of the marriage prison (`bt_vm`) after the first gate.
- `G.player.guise` plays as another figure (set with `unarmed` in on_enter; level_loader resets it). `tools/walk_frames.py.txt` makes a walk from the 8 standing pictures. `SNOW=1` in dress.py = deep winter.
- **2026-12-28 10:50 (Claude), NOT DEPLOYED:** his photo bugs: Saschiz (inn sign with a jug, stray garden, tree on the chimney), Crit (apple trees: `tree(...,7)` = green with apples in props.py, bench off the bridge, tree out of the street), the clearing on the road (`fray()` in woodkit.py), the E tag never covers the hunter's face. Sighisoara: hearth, cauldron, gridiron, hams (`town.py yard()`), stairs in worn blocks, oriel in carved timber (`lib.py house(bay=)`); walk mask unchanged.
- Sabre: `tools/sabre.py.txt` (then `--notrousers`, `--nohat`) keeps it in the right hand in all walks; west walk = east mirrored.
- **NAMES (28 Dec, his decision): the merchant is only "Laurentiu" (ids vlad/bvlad/cartvlad stay), the friend is only "Vlad"** (ids vladmarin/vmlast). Vlad: tall, handsome, left by every woman, last by Salma; sad and complaining, does NOT cry. Fills the cup at the Cris feast, cheers every bad idea in the memories, fifth witness in Malancrav (vm_listen / vm_drink), guest at the wedding. Figure from PixelLab (character 0d81f2ae-723d-4b04-b39f-d7cd5377db0d, 72 px, 6-frame walk).
- `belltower.gd` + sprites/Scenes/belltower (pack "cris"): the "stones" memory ends in a climb after Vlad, who shouts SALMAAAA; barrels roll down, Space dodges; the hunter is led along `way.json`. Map: `tools/blender/town/belltower.py`, `belltower_export.py`. Sounds salma, salma_2, barrel_roll (PixelLab). Test: `tests/tower_climb.gd`.
- Saving: `scripts/ui/pause_menu.gd` (autoload Pause, State.PAUSE): Esc = back / save on 3 leaves / load / main menu; "Saved journeys" on the title. user:// (IndexedDB), exact spot in village streets, else the village. Test: `tests/save_menu.gd`.
- 2026-12-28 midday (Claude), pushed, NOT deployed: bell tower fits its outside (one small window, wooden gallery). Bestiary: 16 REAL prints of 1487-1864 (the owner refused generated and Blender-made ones as AI slop; keep to real ones), `.ai/style/bestiary_1500/` -> `tools/bestiary_prints.py.txt`, credits in `sprites/UI/print/CREDITS.md`, all texts rewritten in plain full sentences. Knocked out: `scripts/actors/knocked_out.gd` (sparrows, stars or a bump by chance, modelled in `knock.py`, cut by `knock_cut.py`; see them with `?level=cellar3&flags=test_ko,sig_cellar`). Bedding and tallow candles remodelled in `clib.py` (`bedding`, `candle`), rooms cel2, cel3, crypt, dracul, malcrypt, tintower rendered again. The giant's children walk home behind the hunter (`SxQuest.at_heel`, `Prop.heel`; test `tests/children_home.gd`); Ilinca's lines and the narration `saschiz_0.mp3` match it. Save by link: `scripts/core/journey_link.gd` (save -> gzip -> base64 after `#journey=`, ~1000 letters, checked and cleaned on the way in; nothing goes to a server), pause menu 'Play on another device', C on a leaf under Load; opened link lies on top as 'From the link', the device's own last hunt moves to an empty leaf. Test `tests/journey_link.gd`.
- 2026-12-28 (Claude): all four open points closed. Loading pictures for winter1507, cloasterf, copsa, tintower (`tools/print_places.py.txt <id>`, `tools/load_views.py.txt <id>`); Closterf and Copsa on the road map (`STOPS` in hud_map.gd); lvl_gorge recording trimmed to its first sentence; `walk_town.gd` now goes round props, walks the nearest place next and takes "part parts": biertanfort 1453, winter1507 316, copsa 318, cloasterf 120 places, all reached. Dog portraits crop the head; ridge_barrier without its snow square. DEPLOYED 2026-12-28 ~03:05 (all of the above is live).
- He is called "the Keeper" in every line the player sees (owner: "sexton" is a strange word); ids, flags and file names still say sexton. The one in Mălâncrav is "the bell-ringer". New full story (Romanian, plain words, not built yet): https://claude.ai/artifact/87nmh8VLEz7ED9VE6T81Vv. Write to the owner in simple Romanian, names instead of pronouns.
- Vlad's covered cart: modelled in `vcart.py`, lifted out and put to the PixelLab horse by `vcart_cut.py` -> Props/horse_cart.png + _shadow; drawn 1:1 with the figures. Place it with `Road.cart()`. Props shown at a fraction of their size look broken: draw them at 0.861 (one pixel to one pixel). Cloth and clothes: undyed, woad, madder; no bright purple or yellow (his remark).
- **2026-12-27 15:00:** the burrows' rope bridge can be walked (`tools/burrows_bridge.py.txt`, run it again after any cexport of cel2). Stew, pot and fire remodelled (`cellar3.py`, `clib.fire`). New troita after the PixelLab one (`troikit.py`, used by vkit and viscri). People on the roads were silent: an npc needs `talk(npc)` in the level, `use(p)` only gets clues and tasks. Vlad's cart stops at the start of the Sighisoara-Viscri road. New pack saddle sprite.
- New tests: `hidden.gd` (people behind painted objects; the two Sighisoara stall hits are false), `mute.gd` (E on everybody, who stays silent), `road_vlad.gd`, `door_probe.gd`. story.sh jumps between places, so run `walk_town.gd` on interiors too.
- **2026-12-27 afternoon, web loading:** live levels did not load because GitHub Pages gzips the packs, the browser unpacks them and Godot tried to unpack them again. `HTTPRequest.accept_gzip = false` in `scene_packs.gd` is what fixes it: never remove. Test web builds with `python3 tests/sweep/gzip_server.py 8799 build/web` (serves like GitHub), NOT plain http.server. Packs are asked for with `?v=<build>`; `data/build.json` (ignored by git, written by `tools/pack_scenes.gd`) carries the version and pack sizes; music, beds and voices are in `scene_sound.pck`; the first place and the sound are fetched on the title page. index.pck 73 -> 42 MB.
- Title page: `Story/act_2.png` with the red disc. Loading page (`LoadPage` in game_hud.gd): the engraved `place_<id>.png` takes on the colours of `view_<id>.jpg` as the pack arrives; after a map changes run `tools/print_places.py.txt` and `tools/load_views.py.txt`.
- Maps: houses off the roads, new bridges (`bridgekit`, `bridgewater.py` closes the water under them), Malancrav ring wall closed, rock faces `crag`. Render only changed pieces with `tiles.sh <name> <rows> <tiles|-|all>`. Live since the afternoon deploy: loading fix, title, loading page. The new maps are NOT live yet. `walk_town` on biertanfort gets caught on the brazier by the church door and market2; `door_probe.gd` shows the door is reachable; story.sh passes.
- 2026-12-24 (Claude): Title, chapter select, bestiary, road map, village map and journal redrawn from the UI sheet (`tools/ui_sheet_cut.py.txt` cuts book, scroll, icons, ink maps `place_<level>.png` and the dusk title). Bestiary texts still tell the OLD story (salt mine, Strigoi Vlad, Pfarrer Lukas; Katharina and Rozalia clash with the new townsfolk): rewrite. When a painted place gets a new picture, rerun that script. Textures drawn in _draw must be cached in a member (else they show white).
- 2026-12-26/27 (Claude, night): EVERY place is now modelled in Blender (tools/blender/town/, work folder /tmp/w/town), nothing painted or low-poly is left on the main road. New: road_stretch (one map, six small encounters; test `tests/road.gd`, browser `?level=road_stretch&route=apold_cris`), stana, Church on the Hill, Dracul's house, longer maze (81 rooms on the dog's way). Altars, pulpits, rugs, wall paintings and the 1515 door are pixel paintings from .ai/style/altars laid in by halls_art.py (dress -> halls_art -> cexport); Biertan's is the owner's own reference altar. Frost by sun and shade in dress.py. Map pages: tools/print_places.py.txt.
- Story: UNIVERS.md is the bible (voices, history, liberties). All dialogue from Viscri to the wedding rewritten. Runs end of summer to 13 Nov 1521. tests/story.sh passes.
- Fights: three-blow combo, buffered input, stagger, telegraphed bites (player.gd, enemy.gd). Sound: recordings, audio/CREDITS.md; some older music has no recorded licence (listed there).
- Not deployed since 2026-12-22.
- 2026-12-24 (Claude): ONE REPOSITORY: github.com/Roveraxel/Biertan (public): `main` is the project, `gh-pages` the live game. `Biertan-2026-10-17_12-50-44` is retired, do not push there (in the Claude session `origin` resets itself to the old address: push to the remote `github`). Sighișoara collisions redone (tools/sig_city_mask_README.txt step 7), small cut-outs (tools/sig_city_small_cutouts.py.txt), the shadow behind buildings now follows him every frame. Walk test 143/143. Not deployed.
- 2026-12-24 (Claude): Conversations with topics (`scripts/quests/talk.gd`), all of Sighișoara act I written for it, three new people (Lukas the night watchman, Katharina, Rozalia), Georg talks. Choices that matter: pay 30 or 10 in front, five coins for the spiriduși, how the captain is treated, giving Lukas his 12 coins back. Mouse works in dialogues. Test: tests/talks.gd. STORY PASS. Not deployed. OPEN THREAD: Rozalia's son Ionuț, green hat, went to Biertan with roof tiles; decided by the owner: he is ALIVE in Biertan, enthralled by the baron, and gets a full quest to snap him out of it; Rozalia hears of it on the way back.
- 2026-12-24 (Claude): New interface in game_hud.gd from the owner's UI sheet (HUD frame, parchment dialogue with portraits, wax-seal objective, wooden E tag, toasts); fonts Grenze. Names over heads are gone; Azorel gives way to anybody else for E. Sighișoara act I dialogue rewritten in the Gothic manner (STYLE section 17), Thomas has a question list. STORY PASS. Not deployed. To do: map, journal and title in the same frame; finer portraits; the old voice everywhere after Sighișoara.
- 2026-12-24 (Claude): STYLE.md RESTORED (sections 1-14 were lost on 2026-11-20) with section 16: the current painted Sighișoara is the anchor; Viscri and the cellar are rejected by the owner and get new pictures. New gate `tools/style_check.py.txt`. The crypt prompt of 2026-12-23 is on hold (it used the rejected cellar as its style).
- 2026-11-22 (Claude): All villages (Saschiz, Șapartoc, Apold, Mălâncrav, Richiș, Criș added to Criț, Viscri, Sighișoara) are sprite world now (`WorldBuilder.SPRITE_TOWNS`). New Romanian prispă house sprites `h_ro`, `h_ro2`, `h_ro3` (PixelLab). House pictures that would stand on a road are nudged off it instead of dropped. Yard fences are drawn wooden post-and-rail; cemeteries use cross/mound/headstone sprites. Saschiz: Hanul Cetății (house nearest the square, `inn` flag) and stacked boulders; Șapartoc: Radu's inn drawn wide with a bigger garden, Ana's hammock kept off the lane. Antigravity Track B items are taken over by Claude.
- 2026-11-21 (Claude): `godot` branch merged into `main` (a5041d2): Sighișoara is now the sprite world (Sprite3D houses, cobbled square, stalls, chestnut, café tables, gate wall). PULL `main` BEFORE ANY EDIT or you will overwrite it. Fixed: `road_stretch.gd` called Village-only `add_troita()`/`finish()` (game broke on the first road), `apold.gd` called `prop()` (now `prop_by_id`), Stâna lamb and fire tasks paid out again on every reload (now side flags `stana_lamb`, `stana_fire`). Edits to `world_builder.gd`, `mats.gd`, `model_kit.gd`, `sighisoara.gd`, `decor.gd` on 11-20 broke the agreed split; send changes to those as proposals.
- 2026-11-20 (Claude): WORK SPLIT: Claude makes all building and prop sprites (Meshy to `tools/render_iso.py` pipeline) and owns `world_builder.gd`, `mats.gd`, `model_kit.gd`. Antigravity: level scripts for Saschiz, Șapartoc, Biertan, Apold, combat, traversal, audio only; no building models and no edits to those three files. See note at top of `LAYOUT_AND_ASSETS_PLAN.md` and `CHANGE_REQUESTS.md`.
- 2026-11-20 (Claude): Sprite-world pilot on Sighișoara only. Buildings are sprites (`sprites/World/h_*.png`, `tower_cellar`, `gate_tower`) made by Meshy image-to-3D from the user's Nano Banana sheets, rendered with `tools/render_iso.py` (Blender, 52° pitch, outline + posterise). `WorldBuilder._sprite_building` places them with variant picking; Sighișoara ground is paved cobble, warm daylight ambient, `_frontage()` adds facade rows on the square. Branch `visual/meshy-environment-pack` (untextured previews) is superseded by this pipeline and not integrated. Not published yet.
- 2026-11-20 00:45: Added the Nano Banana reference sheets in `.ai/reference/` and a section 13 in STYLE.md; ModelKit now supports `beam_*` (dark framing) and `stone_*` parts; new two-storey half-timbered house_saxon (local only so far).
- 2026-11-20 00:30: Added `.ai/STYLE.md`, the design system (scale, characters, models, colour, light, materials, props, UI, story art, checklist), built from the values in the code; linked from ARCHITECTURE.md.
- 2026-11-16 23:30: Re-recorded the 11 earlier Fish Audio lines via ElevenLabs (Lily `pFZP5JQG7iQjIQuC4Bku`, `eleven_multilingual_v2`) so all 29/29 narration lines in `audio/voice/` use one consistent voice (~5,593 ElevenLabs credits remaining). Re-imported in Godot 4.7.2 and rebuilt Web export.
- 2026-11-16 23:25: Generated all 18 missing Lorena narration MP3s into `audio/voice/` via ElevenLabs (`eleven_multilingual_v2`, Lily `pFZP5JQG7iQjIQuC4Bku`, `tools/gen_voice.py`), imported into Godot 4.7.2, and rebuilt Web export (`build/web/index.pck`, 89 MB, exit 0).
- 2026-11-16 23:14: Placed new Meshy-rendered `Decor` props in `stana.gd`, `saschiz.gd`, `vineyard.gd`, `gorge.gd`, and `hillchurch.gd` (verified with `tests/chk.gd`). Installed Godot 4.7.2 Web export templates and ran `--export-release Web build/web/index.html` cleanly (exit 0; `index.pck` 87 MB). Missing 18 narration MP3s left silent until Fish Audio / ElevenLabs API key is provided.
- 2026-11-16 23:08: Completed final batch of 25 Meshy prop sprites in Blender (`cooking_hearth`, `wooden_bench_3d`, `wicker_baskets`, `coal_storage`, `carpentry_bench`, `rainwater_barrel`, `laundry_rack`, `kitchen_counter`, `flour_barrel`, `leaf_litter`, `dead_branches`, `herb_garden`, `pumpkin_plant`, `cabbage_plant`, `barley_patch`, `rye_patch`, `wheat_patch`, `vineyard_grape`, `red_currant`, `harvest_basket`, `clay_pots`, `onion_cluster`, `carrot_plant`, `iron_candelabrum`, `wooden_handcart`), registered in `Decor.SIZES`, imported & verified in Godot 4.7.2. All 173 Meshy tasks now processed (81 sprites in `sprites/Props/` + 41 big structures/trees in `assets/meshy/staging/`).
- 2026-11-16 22:58: Batch-rendered 20 more 0-credit `--tint` Meshy props in Blender into `sprites/Props/` (`forest_boulder`, `fallen_log`, `woodland_mushrooms`, `forest_ferns`, `berry_bush`, `wild_flowers`, `village_cow`, `village_sheep`, `geese_trio`, `cheese_wheel`, `rye_bread`, `grain_sacks`, `market_produce`, `market_counter`, `market_textiles`, `smith_tools`, `weapon_rack`, `ritual_stones`, `quarry_winch`, `wine_rack`), registered in `Decor.SIZES`, and verified in Godot 4.7.2 (`tests/chk.gd`).
- 2026-11-16 22:52: Staged 30 additional Meshy structures/trees in `assets/meshy/staging/structures/` and batch-rendered 20 more 0-credit `--tint` props in Blender into `sprites/Props/` (`livestock_trough`, `water_pump`, `sluice_gate`, `pack_saddle`, `farm_wagon`, `wagon_wheels`, `hitching_post`, `handbell_stand`, `notice_board_3d`, `grave_markers`, `votive_candles`, `roadside_shrine`, `wayside_cross`, `balance_scale`, `market_pottery`, `blacksmith_bellows`, `blacksmith_forge`, `laundry_tub`, `butter_churn`, `wine_press`; ~3 KB each) and registered them in `Decor.SIZES`.
- 2026-11-16 22:43: Applied and verified in Godot 4.7.2 headless (`tests/chk.gd` all `can_instantiate=true`, 0 script errors): `hillchurch.gd` (bell placement/whole-church stun + fight-start trigger), `bt_quest.gd` (softlock fix), `decor.gd` (16 new prop sizes), and `forest.gd`/`crisforest.gd`/`critforest.gd` folklore prop placements. Web export failed only due to missing Godot 4.7.2 Web export templates (`web_nothreads_release.zip`).
- 2026-11-16 22:35: Added 0-credit `--tint` procedural texturing in `tools/render_sprite.py` and batch-rendered 12 more props from free Meshy previews into `sprites/Props/` (`pig`, `anvil`, `donkey`, `goat`, `watermill`, `footbridge`, `milestone`, `grindstone`, `plough`, `dead_tree`, `tree_stump`, `stepping_stones`; ~2.5 KB each).
- 2026-11-16 22:25: Meshy asset pack (Gemini): refined & downloaded 6 folklore props + Stână hut (70 credits used, 1,200 remaining) and 8 free architectural preview GLBs into `assets/meshy/staging/`. Rendered 4 smaller props in Blender (`tools/render_sprite.py`) into `sprites/Props/` (`hanging_charms.png`, `witch_effigy.png`, `bone_totem.png`, `forest_offerings.png`, ~2 KB each) and wrote `.ai/proposals/meshy_folklore_integration.md` for Claude.
- 2026-11-16 22:02: Proposed `.ai/proposals/biertan_softlock_fix.md` (Gemini): fixes the T6 Biertan/sacristy softlock (`bt_quest.gd:264-268`) so players missing any of the 9 tokens can still return down the road to fetch them.
- 2026-11-16 21:57: T15 (tools/render_sprite.py, Gemini) tested and verified in Blender 5.3.0 on `models/chapel.glb`: generated all 8 128x128 transparent pixel-art PNGs in `tools/render_out/test_chapel/` with clean edges and consistent lighting. Marked T15 done.
- 2026-11-16 21:46: T3 (.ai/proposals/hillchurch_t3_fixes.md, Gemini) proposed: bell placement/whole-church stun radius and fight-start trigger fixes for `scripts/levels/hillchurch.gd` (not applied/compiled; Godot not installed here). T15 Blender run blocked here (`blender not found`).
- 2026-11-16 21:40: T15 (tools/render_sprite.py, .ai/proposals/blender_sprite_render.md, Gemini) written but NOT run: Blender is not installed here, only a Python syntax check was done. T4 (all 83 .gd files have a codemap file, checked by script) and T12 (covered by T10b, rejected as already applied) set to done, by Gemini. T3 left to Claude (needs .gd edits).
- 2026-11-16 10:00: all villages checked with the meadow ground (Criș, Criț, Saschiz, Richiș, Mălâncrav, Viscri, Biertan): no clashes. Spruces and wilds/forest broadleaf crowns now use the green palette (`Trees.SPRUCE_A/B`, `Trees.leaf_color` in `_wilds`). Typing cleanup applied: `-> Variant` on `Village.cross`, `alpha_pos`, `_occupied`; `signal died/hurted/fled/call_thralls(e: Enemy)`. Church interior renders correctly; the fight phases could not be run in the slow headless browser and stay unverified. Dog bark added. Web build republished.
- 2026-11-16 09:55: T14 (.ai/DRAFT_backlog.md, Gemini) done: delivered backlog designs for village recaps in Lorena's voice, lamp shades, 10 Limousin cow jokes, footprint multi-mesh ring buffer, stână hay ground texture, Surorile Osoianu music allocations, and privacy-safe playtest analytics.
- 2026-11-16 09:50: T7 (.ai/DRAFT_quests.md, Gemini) done: delivered 5 story drafts for backlog (2 Criț subquests on distaff in millrace & red thread on well, Saschiz children sun-chant scene, Sfânta Vineri in-story explanation of Friday taboos, peppery milkcap mushrooms & Ottoman raiders side story, and Saschiz market piglet dispute).
- 2026-11-16 09:48: T2 (.ai/REVIEW_narration.md, Gemini) done: rewrote all 29 spoken narration lines in Lorena's dry, fond Transylvanian storyteller voice; verified every line is strictly under original byte length (saving 798 bytes total for Fish Audio credits).
- 2026-11-16 09:45: T10 (.ai/proposals/villager_names.md, .ai/proposals/forest_tree_palette.md, Gemini) done: delivered proposals for (a) regional names for unnamed NPCs across Apold, Biertan, Criș, Criț, and Mălâncrav; and (b) zero-node Batch-surface crown family palette for forest edge trees in _wilds().
- 2026-11-16 09:42: T13 (.ai/REVIEW_features.md, Gemini) done: verified all 7 features by reading code paths (act cards in level_loader.gd, balaur_rise film and serpent shader, 48 walk frames across 8 directions for all 6 PixelFigures, non-destructive Village.compact/trim, sequential Biertan night gates, Sighișoara postern gate access, and church fight progression phases 0-4).
- 2026-11-16 09:38: T11 (.ai/REVIEW_villages.md, Gemini) done: verified all 9 village levels using Mats.ground() (px_meadow at 2.6 m tile); checked ground tints (flagged dark Color("2c3326") / Color("2a3224") and 360-count scatter mud decals); confirmed all decor names across all villages match decor.gd.
- 2026-11-16 09:35: T6 (.ai/QA_CHECKLIST.md, Gemini) done: mapped full level-by-level QA walkthrough (all 18 levels/stages from Stână to Church on the Hill), flags set, audio/visual cues, and discovered critical potential softlock at Biertan Sacristy Door if 9 tokens are missing during bt_night.
- 2026-11-16 09:30: T8 (.ai/REVIEW_folklore.md, Gemini) done: fact-checked bosses, dialogue, and stories against Pamfile, Coman, and Cosma; flagged pop-culture vampire naming/bat swarms in vampire_boss.gd, Limousin bull parody, and garlic-throat tropes; verified authentic Marțolea, Solomonar, Cățelul pământului, funeral-wedding, Iele, and Uriaș motifs.
- 2026-11-16 09:25: T5 (.ai/REVIEW_consistency.md, Gemini) done: audited STORY.md, quests, levels, and STORIES for canon dates (1521/1321/1515), character names (Father Bálint vs Father Imre), Saschiz card mismatch, historical anachronisms (Saxon emigration to Germany, tobacco, New World corn), and modern phrasing.
- 2026-11-16 09:15: T1 (typing) and T9 (missing assets) done by exact scripts instead of a model: `.ai/REVIEW_typing_script.md` (11 risky `:=`, 3 missing return types, 8 untyped params, 29 untyped vars, 4 signals) and `.ai/REVIEW_assets.md` (one real gap: sound `bark` missing; 4 sprite gaps have fallbacks). The earlier local model's raw T1 output is kept as `REVIEW_typing.raw_nemotron_UNRELIABLE.md`. Remaining tasks go to Gemini (Antigravity).
- 2026-11-16 07:00 review: T4 code map 74 of 83 files mapped (9 empty: tunnel, sx_quest, interact, hillchurch, mats, varcolac, vineyard, swinging_hook, rc_quest), lines checked and accurate. T1 typing review rejected, see `.ai/REVIEW_typing.review.md` (wrong line numbers, one harmful suggestion). No .gd file was changed by the local model (checksums equal). Runner now strips thinking text and numbers lines.
- Ground: village ground is now a seamless pixel-art meadow (`textures/px_meadow_diff_1k.png`), macro veil on villages; cobbles warmer. Trees: each crown one colour family (mostly green, a few ochre/rust). Sexton-defeat film: `sprites/Story/sexton_1.png`, STORIES `sexton_end`, shown before the judgement; narration line `sexton_end` not recorded yet.
- AUDIT: another AI edited `world_builder.gd`, `trees.gd`, `mats.gd` on the Mac and broke compilation; rejected and saved to `.ai/proposals/`. Details in `.ai/AUDIT_2026-11-16.md`. New rule 0 in ARCHITECTURE.md.
- Web build republished (5 data parts; PARTS list in index.html updated).
- Church on the Hill is now a church interior (nave, pillars, pews, altar, crypt slabs): walking up the aisle starts the wedding, the dead rise from the slabs, wolves come in at the door, the sexton enters by the door. New bell rope by the tower door stuns the dead for 4 s (8 s cooldown) and restores guest courage. Texts changed from graveyard to church. Not yet playtested end to end. No Meshy model used for the interior (procedural level plus existing textures).
- Narration: 11 of 28 lines recorded in the Romania voice (drama-3) into `audio/voice/`: prologue, descent, recap_sighisoara 0-2, act_2, flash_cup, flash_twig, flash_stones, flash_stones2, recap_cris_0. `Narration.VOICE` updated. Web build republished.
- Sighișoara: postern gate cut into the town wall by the Butchers' Tower, guild sign moved beside the outside cellar door.
- Meister Thomas (`npc_butcher`): 6-frame walk cycle in 8 directions.
- Added `PROJECT_CONTEXT.md` (repo root, also on GitHub `Roveraxel/Biertan` main) and this `.ai/` folder.
- Earlier this week: act cards, balaur film and ripple animation, Casa Vlad Dracul interior, compact villages, Biertan gates, walking Azorel / earth dog / vârcolac, Lorena narration hooks (`scripts/core/narration.gd`).

## Known Issues
- Sprite style differences between NPCs (cast consistency) are unresolved; scales are already uniform.
- 17 narration lines still unrecorded (Fish free-plan credits ran out; they refill on the next cycle): recap_cris_1-2, supper_biertan 0-1, act_3, balaur_rise 0-1, act_4, and the 9 `lvl_*` lines. Missing lines are skipped silently. Voice: "Romania" `6d76b9c0a0c54f6a97a1c1748270cee1`, model drama-3 with [bracket] directions.
- Final fight in the church: bell placement and fight start are poor; no film after the sexton is defeated.
- Character sizes and styles are inconsistent across the cast.
- Some Thomas walk frames show a grey shirt without the apron.
- Unverified in game: postern gate leaves, act cards, balaur film, compact villages in all quests, Biertan gates.
- Pushing from the Mac shell is blocked in the Claude desktop sandbox; push from a normal terminal.

## Next Steps
1. Record the remaining 17 narration lines when Fish credits refill (about 2,000 credits needed), add to `audio/voice/`, rebuild.
2. Playtest the new church fight and the sexton film card.
3. Check haystacks and remaining tree variety in the forests; cast sprite style consistency (needs PixelLab regeneration, not done).
4. Cast consistency pass.
5. Playtest and verify the unverified items above.

## Task Board
Code changes go through the proposal and review loop described in `.ai/ARCHITECTURE.md` (Proposal and review loop). Rules: first read `.ai/LESSONS.md` (mistakes not to repeat). One owner per task. Only edit the files named in your task. Write results to the named output file under `.ai/`. When done, change the status here to `done` and add one line to Recent Changes.


### Model routing (who runs which task; Claude reviews every result)
Gemini works in Antigravity (workspace: this folder) and takes all review, report and writing tasks: T2, T4 (rerun for the 9 files without a codemap file), T5, T6, T7, T8, T10, T11, T13, T14, T15. T1 and T9 were done by exact scripts. Anything that edits `.gd` files is Claude only (compiles, tests, publishes). The local Ollama model and its scripts (`tools/run_task.sh`, `tools/run_all.sh`) are retired.
Agent prompt: "You are Gemini in Antigravity. Read .ai/HANDOFF.md and .ai/LESSONS.md and follow their rules. No edits to .gd, scene or asset files. Task: <id>." Take line numbers from the numbered file, never count yourself.

### T1: GDScript static-typing audit (owner: Gemini, status: done, by script: see REVIEW_typing_script.md)
Scope: read-only review of `scripts/ui/`, `scripts/quests/` and `scripts/actors/`.
Output: `.ai/REVIEW_typing.md` containing, per file, a list of `line: problem: suggested fix` for
- variables, parameters or returns without a declared type where the type cannot be inferred,
- `:=` on Variant results (dictionary `.get()`, `call()`, untyped array elements),
- loops without a typed iterator over typed data,
- signals declared without parameter types.
Do NOT modify any `.gd` file. Claude applies the fixes afterwards.

### T2: Narration copy review (owner: Gemini, status: done, by Gemini)
Scope: read `scripts/core/narration.gd` (the LINES dictionary).
Output: `.ai/REVIEW_narration.md` with suggested rewrites that sound more spoken and more Transylvanian-storyteller (short sentences, dry humour, Lorena fondly mocking the hunter, English with a light Romanian flavour). Keep each line under the original byte length so recording credits are not exceeded. Do NOT edit the .gd file.

### T3: Final fight in the Church on the Hill (owner: Claude, status: interior done; sexton-defeat film pending)
Files: `scripts/levels/hillchurch.gd`, sexton boss, a new church interior level, story card after the sexton falls. Other AIs: do not edit these.


### T4: Code map (owner: Gemini, status: done, by Gemini; all 83 .gd files have a codemap file)
Read every `.gd` file under `scripts/`, one at a time. For each file write ONE small file `.ai/codemap/<path with / replaced by _>.md`, for example `.ai/codemap/scripts_world_trees.gd.md`, containing exactly one line: `path: what it is, key public functions, which levels or quests use it`. Never write to `.ai/CODEMAP.md` yourself (Write overwrites the file and loses earlier lines); Claude merges the small files. Skip files that already have a file in `.ai/codemap/`. Do NOT modify any `.gd` file. When every `.gd` file has a codemap file, set T4 to done.

### T5: Consistency and anachronism review (owner: Gemini, status: done, by Gemini)
Read `STORY.md`, `scripts/quests/*.gd`, `scripts/levels/*.gd` dialogue strings and `scripts/core/game_manager.gd` (STORIES). Output `.ai/REVIEW_consistency.md` listing contradictions as `file:line: problem: suggested fix`. Canon: game year 1521; the baron died unmarried in 1321 ("two hundred years"); sacristy door 1515; Biertan; character names and roles must match across files. Also flag any dialogue that sounds modern. Do NOT edit the files.

### T6: QA checklist (owner: Gemini, status: done, by Gemini)
From the quest scripts, write `.ai/QA_CHECKLIST.md`: per level, the steps a playtester should do in order, the flags set (`G.side_add(...)`), and what must visibly happen. Mark steps that look impossible to complete from the code. Read-only.

### T7: Story drafts for the backlog (owner: Gemini, status: done, by Gemini)
Write drafts (not code) to `.ai/DRAFT_quests.md`, grounded in `STORY.md`, in Romanian folklore (use Tudor Pamfile, Mihai Coman, Aurel Cosma Jr.; no pop-culture versions), and in the game's tone (dry, warm, Lorena mocking the hunter):
1. The Criț subquests (two short ones).
2. A scene where village children sing.
3. Sfânta Vineri: a clear in-story explanation of who she is and what she wants.
4. The mushroom and Turks side story.
5. The Saschiz market.
Each draft: location, NPCs, steps (what the player sees and does), reward, 6 to 10 lines of key dialogue. Keep drafts short. Claude implements the chosen ones.

### Who does what
- Claude: all code changes, builds, publishing, Meshy and PixelLab art, narration audio, the sexton-defeat film, natural ground/grass/haystacks/trees, character consistency.
- Gemini (Antigravity): read-only reviews, code map, QA checklist and story drafts, written to `.ai/` only.
- ChatGPT: reserve only, because the monthly quota is almost used. Use it for a second opinion on a hard design question, nothing routine.
- After a Gemini task: change its status to `done` here and add one line to Recent Changes in HANDOFF.md.

### T8: Folklore fact-check (owner: Gemini, status: done, by Gemini)
Read all dialogue, STORIES and `scripts/bosses/*.gd` text. Output `.ai/REVIEW_folklore.md`: every place where a creature, rite or custom differs from the Romanian sources (Tudor Pamfile "Mitologia poporului român", Mihai Coman "Mitologie populară românească", Aurel Cosma Jr. "Cosmogonia poporului român", the Solomonar and Cățelul pământului references in memory), as `file:line: what the game says: what the source says: suggested fix`. Also list anything that comes from pop culture and not from folklore. Do not use Adevărul as a source. Read-only.

### T9: Missing asset scan (owner: Gemini, status: done, by script: see REVIEW_assets.md)
Find every `res://` path and every sprite or sound name used in `scripts/` (`add_decor("name")`, `Audio.sfx("name")`, `FIGURES`, texture names in `Mats`). Output `.ai/REVIEW_assets.md`: names that have no matching file under `sprites/`, `audio/` or `textures/`, with the file and line that uses each. Read-only.

### T10: Proposals for the open issues (owner: Gemini, status: done, by Gemini)
Write proposals only, into `.ai/proposals/` as `NAME.md` (plan in plain words and the exact code you suggest in a fenced block, nothing applied): (a) a gentle regional name list for the villagers who currently have none (check `scripts/levels/*.gd`); (b) a small, cheap way to make the forest edge trees (`_wilds()` in `world_builder.gd`) follow the new one-colour-family palette in `Trees.leaf_color` without extra nodes. Claude reviews, compiles and applies.

### T11: Village ground and tree check by code (owner: Gemini, status: done, by Gemini)
Gemini cannot see the game, so this is a code review. For every village level (`Mats.is_village`), list in `.ai/REVIEW_villages.md`: which ground material is used (`Mats.ground()` now uses `textures/px_meadow_diff_1k.png`), any `add_patch` or ground colour set in the level that would clash with a green meadow (dark tints, `ground = Color(...)`), roads or cobbles with tints that look wrong on green, and any tree or decor placed through `add_tree` / `add_decor` with a name that is not in `scripts/actors/decor.gd`. Read-only. Claude then screenshots the flagged villages.

### T12: Forest tree palette (owner: Gemini, status: done, by Gemini; covered by T10b, rejected as already applied)
Combined with T10(b). Output only the proposal file; do not edit `.gd`.

### T13: Verify by reading (owner: Gemini, status: done, by Gemini)
For each feature below, trace the code path and write `.ai/REVIEW_features.md` saying "reachable" or "broken: <why>" with `file:line`:
1. Act cards: `_act_card()` in `level_loader.gd` (act_2, act_3, act_4 conditions).
2. Balaur film `balaur_rise` and the balaur animation in `storm_balaur.gd`.
3. Walking animations: files named `walk_<dir>_<n>.png` exist for every `npc_*` and creature that uses `PixelFigure` with walking (earth dog, vârcolac, Azorel, Matei, the sexton, Meister Thomas); check the frame counts match the code.
4. Compact villages: `Village.compact()` and `_trim_edges()` do not remove or move anything a quest needs (props listed in the quests' `target`, `spots` and `add_prop` ids).
5. Biertan gates: the night gates open only after that ring's guards are beaten (`biertanfort.gd`, `wood_gate.gd`).
6. The Sighișoara postern gate in `sighisoara.gd` (`WoodGate.make` after `_wall_point`) and the cellar door `cellar_door` position: is the door reachable from the town side?
7. The new church fight in `hillchurch.gd`: every phase (0 to 4) can be reached, `_cold_feet()` fires once, the bell cooldown works, `_judgement()` always runs after the sexton's death (check `died` is connected once).
Read-only.

### T14: Backlog designs (owner: Gemini, status: done, by Gemini)
Write one short design per item into `.ai/DRAFT_backlog.md` (location, what the player sees and does, what Claude must build, in a few lines each): other village recaps (the `recap_*` story cards for villages that have none, in Lorena's voice), shades at lamps (what is meant and a cheap way to do it), Limousin cow jokes (10 short lines), footprints in the snow or mud (a cheap approach for the web build), the stână hay ground texture (describe the texture), more music and boss music (list which levels need which mood, folk, no medieval sound, in the style of Surorile Osoianu), analytics (what to measure for a 2-hour playtest and a privacy-safe way to log it). Keep it short; no code.


### T15: Blender sprite render test (owner: Gemini, status: done, by Gemini; tested in Blender 5.3.0 on models/chapel.glb -> tools/render_out/test_chapel/)
Write a Blender script. Test before wider use:
- Deliver `tools/render_sprite.py` (Blender Python, run by Alex on the Mac). Input: a GLB path (Meshy model). Output: 8 directions as PNG, 128x128, transparent background, fixed top-down camera, same lighting for every prop, named `rot_<dir>.png` like sprites/Pixel/<name>/.
- Test prop: the church bell (or one pew) for `scripts/levels/hillchurch.gd`.
- Output files only as PNG. No 3D model goes into the game build (web export is about 80 MB).
- Reduce colors to match the pixel-art palette. Claude checks the result in a level screenshot before it ships.
- If it works, extend to the other props and to cast-size consistency (open item 4).
- Gemini writes the script and notes to `.ai/proposals/`; Claude reviews at the next check.
- 2026-11-16 10:30: Gemini audit applied: baron year 1321, Father Bálint, no tobacco/pipe/maize/modern idioms, STRIGOI naming. Forest palette proposal rejected, villager names deferred. Open: sexton "thirty years" vs bell "forty years".
- 2026-11-16 10:15: remaining Gemini outputs reviewed (see REVIEW_gemini_rest.review.md); bell now thirty years; wheat_shock sprite replaces corn_shock.
- 2026-11-16 11:00: recap cards (7, illustrated), hunter voice (7 Fish clips, 107 credits left), Criț subquests: Gerda/distaff and Baba Rada/red thread (flags cr_sub_*, cr_rada_*, cr_knot1-3).
- 2026-11-16 11:15: Saschiz kids sing (flag sx_sing, audio/kids_song.ogg from PixelLab music, take 1); Sfanta Vineri explains Friday in critforest.gd offering().
- 2026-11-23 (Claude): IN-GAME LAYOUT EDITOR. F4 on any level: camera pulls back (G.State.EDIT), click to select, drag to move, Q/E turn, R flip, Del remove, Ctrl+Z undo, Ctrl+S save, WASD/wheel pan+zoom. Palette: houses (sprite picks), stone wall pieces, fence/railing props, all Decor props, dirt/cobbled roads (road tool: click points, right click/Enter finishes; Shift+click on a road inserts a point; drag handles). Edits live in levels/layout/<id>.json (LayoutEdit applies them after the generator in level_loader). Web: stored in localStorage (biertan_layout_<id>) and "Export file" downloads <id>.json to commit. Files: scripts/core/layout_editor.gd, scripts/world/layout_edit.gd; WorldBuilder.rebuild(), b.manual/b.sprite/b.picked on blocks.
- 2026-11-23 (Claude): Layout editor brushes and collision. Press-drag paints stone wall pieces (turned along the stroke), fence props (wattle fence, railing, planks, post, boulder; with collision radius) and roads (a point every 90 px); Shift+drag brushes any prop. V toggles the collision view: every shape in Level.solids is drawn red; click to move, Q/E turn, drag corner handles to resize, Del removes (also from the pathfinder's walls and off the owning building); "Add box" drags a new Level.cboxes box (solid + pathfinder). Saved as solids_removed / solids_changed / cboxes in levels/layout/<id>.json. Shapes are keyed by LayoutEdit.stamp_solids before layouts apply. Hand-laid wall blocks (b.user) skip wall-end gate logic and chunk merging.

## 2026-11-30 (late) — Alex's testing list
- Stâna: lamb caught in brambles (rose_bare), stands up and trots into the fold when freed; hut smaller (165x102, h36).
- Fading buildings keep their own cast_shadow (level_base `cast0`): Sighișoara house cards no longer flash shadows. Sighișoara: enclosed grass flooded to earth.
- Road stretch: crate/pack/parcel sprites; scarecrow enemy now has a figure (Decor child) and stands clear of the haystack (was the invisible attacker).
- Viscri: squeeze replaced by MapData.crop (church ±2500x1700 kept, far survey spots pulled into the edge band via m.tp); fort ring 1.3x.
- Fainted enemies lie flat (PixelFigure.set_lying). Criț: fruit trees instead of forest (plant_trees fruit=true).
- Saschiz: forest gaps at fortress path / road west / south road; pointer goes straight to the target (no waypoint jitter); new Meshy altar models/interior/altar_saschiz.glb; saschiz_church.glb re-imported (missing extracted texture).
- Giant boulder = forest_boulder sprite; recap_saschiz.png giant has a Viking beard (Meshy nano-banana-pro edit).
- Șapartoc: Radu's inn always stands (moved off street, exempt from trim); bull walks with its charge clip; spawns on free ground. Șapartoc & Apold compact_k 0.62, trim_k 0.3. priest_sleep 0.55.
- Apold night of the dead moved into apold_church (table in the nave, floor graves, Costache through the door; quest = ApQuest in night mode).
- Test params: ?noshadow, ?faintall.

## 2026-12-01 — Azorel always at heel; Ana card
- Azorel follows the hunter everywhere after the Stâna (level_loader._azorel_at_heel; skipped only at stana, hillchurch and where a level sets its own follower). Story rewritten so he never stays with Lorena: Sighișoara inn line, Viscri arrival, vis_done farewell, Vlad's and Lorena's notes (road.gd), act_4 card + narration text (no wound; he runs ahead to the step and finds the cloth), v3 cloth/scent scene, Criș forest bear line, sacristy banner, "limping" removed.
- audio/voice/act_4_0.mp3: short take (105 free Fish credits). Re-record the full line next month (text in narration.gd comment), voice 6d76b9c0a0c54f6a97a1c1748270cee1, drama-3.
- recap_sapartoc.png = Ana ghost card (Meshy nano-banana-pro, house style).
- Villages smaller: Șapartoc 0.5, Apold 0.55, Saschiz 0.72, Criș/Criț/Mălâncrav/Richiș 0.65.
- Biertan square proposal (from Street View of Piața 1 Decembrie 1918) sent to Alex; waiting for go-ahead.
- 2026-12-01: Alex chose ElevenLabs "Sofia" (VFtE8ZLPAiwu8dsGCy5l, eleven_v4) for ALL narration. 39 takes generated, mapping in godot/.ai/voice_sofia_map.txt (key flow_id generation_id). Not yet installed (download host blocked); fetch via creative_get_generations -> full_res_url, save as audio/voice/<key>.mp3, update Narration.VOICE comment. narration.gd act_4 text is already the full line.
- 2026-12-16: Deployed (GitHub Pages) incl. Sighisoara yard z-fight fix. Container was reset: Godot 4.7.2 + Web templates reinstalled under /home/claude/gd, /home/claude/bg relinked. Finale bot (biertanfort, nine tokens, bt_night) now reaches bt_fled; sacristy phase 0 previously had no quest pointer (added spots["altar"] + bt_quest target). Sofia voice files still not installed.
- 2026-12-17: Full audit written to .ai/AUDIT_2026-12-17.md. Feature freeze; Phase 1 (visual sweep, story regression, ground-layer registry, placement validator) comes before further fixes. Moon shadows are off for good (ae42f23, not deployed).
- 2026-12-17: Phase 1 safety net done: `tests/check.sh` (validate + whole-story bot, `--sweep` for screenshots). Run it before every push. Eight defects it found are fixed (see AUDIT_2026-12-17.md). Not deployed.

## 2026-12-18 — Sighișoara painted scenes (painting first)
- Alex chose "painting first": each Sighișoara scene is one PixelLab painting (create_image_pro 688x384, style = his reference), shown exactly as painted.
- PixelLab: call via the Mac bridge MCP with data: URLs (sandbox and Mac shell cannot reach api.pixellab.ai uploads). Meshy/Higgsfield have no credits.
- New level `sig_square` (scripts/levels/sig_square.gd, sprites/Scenes/sig_square.png): `painted := true` → main.gd ortho camera, `cam_size`, `clamp_cam`; world_builder skips wilds/meadow and uses the sunny light.
  Ground quad is unshaded; SX=2.2 map px per painting px, SY=SX/sin(PITCH). STREET_EDGE blocks the houses; OCCLUDERS = cut-outs from the painting, shown at 62% over the hunter while his feet are above their base line.
- Not wired into the story yet: reach it with ?level=sig_square. Next: Alex's OK, then Thomas/townsfolk/quest props and exits, then the other scenes.

### 2026-12-18 — sig_square joins the story
- Stână now leads into `sig_square` (painted market square), not the old `sighisoara`. Its exits go to the old town (`sighisoara`).
- sig_square holds Azorel, notice board, Meister Thomas (until `sig_job`), watchman's chest, six quiet townsfolk. `quest = SigQuest.new()`; SigQuest accepts `sig_square`; after the job its pointer leads to the square's exit.
- Not done yet: way back from the old town into sig_square; further painted scenes (25 PixelLab generations each); old square can still be reached from the old town.
- tests/check.sh passes incl. story bot (stana → fin_done). Not deployed.


## 2026-12-18 — Sighisoara town map (pixel art, segmented)
- New map in sprites/Scenes/sig_town/: 4 quarter PNGs (688x384 each) + sig_town_full.png (1376x768) + README.md (how to regenerate one segment) + src/ (Astra originals).
- Not wired into the game yet. Next: walk areas, house/wall blockers, walk-behind cut-outs, exits (Butchers' Tower, cellar, Viscri).
- sig_lane/sig_south/sig_east.png (separate neighbour scenes) are judged unusable.
- Not deployed.


## 2026-12-18 — sig_town is the Sighisoara level (story entry), church reachable
- scripts/levels/sig_town.gd: the 1376x768 painted map (sprites/Scenes/sig_town/), SX 2.4, camera shows 330 painting px of height and follows the hunter.
- Walkable ground = sprites/Scenes/sig_town/walk_mask.png (172x96, one cell = 8 painting px, white = walkable). Solid shell of hidden blocks is built from it in _walls_from_mask. Edit the PNG to change where he can walk. Generator: tools/sig_town_walk_mask.py.txt (+ tools/sig_town_cobble_detect.py.txt), rename to .py to run.
- Walk-behind cut-outs: OCCLUDERS in sig_town.gd (gate tower, east house, tree, stalls, well, fountain, south row, central row, church).
- Gate (south, under the clock tower) -> old "sighisoara" level (Butchers' Tower, cellar, finale). Church on the hill: path up the stairs NE of the square, door trigger in the court -> "hillchurch"; hillchurch's "down" returns to sig_town at the church court.
- stana now goes to sig_town (sig_square stays in the repo, no longer entered). SigQuest accepts sig_town. Validator: Level.reach_by_mask skips the grid-path reachability check (curving streets); connectivity was checked when the mask was baked (one component).
- To do: way back from the old town into sig_town (old sighisoara still ends the story), cut-outs for the west houses, more props on the stairs, a "stair" quest prop.
- Not deployed.

## 2026-12-18 — way back into sig_town
Old `sighisoara` level has a trigger (spots["up_town"], inside the clock-tower passage) that calls `sig_town.gate_spot()`. CHECK PASS (32 levels, story reaches fin_done). Not deployed.

## 2026-12-19 — Sighișoara is one painted map (sig_city)
- `scripts/levels/sighisoara.gd` is now the painted citadel: Nano Banana render 2720x1530 (`sprites/Scenes/sig_city/sig_city.png`, source in `src/`), SX=1.6. The whole story (Act I bacon quest, Act III finale) lives there; ids, `cellar_door`, `dracul_door`, FinQuest/SigQuest unchanged.
- Walk mask `sprites/Scenes/sig_city/walk_mask.png` (cell 6 px) comes from Alex's own painted collision map (`src/user_walk_paint.png`) plus stairs, the Clock Tower passage, the Butchers' yard and short bridges: `tools/sig_city_walk_mask.py.txt`.
- Old generated town kept in `tools/old_levels/` (script + baked layout). sig_town / sig_square levels removed (their pictures stay in sprites/Scenes).
- LevelLoader: a level can fix its shop stall with `spots["shop"]`.
- Validate 0 issues (31 levels), STORY PASS. Not deployed. Playtest build on branch `playtest` of Roveraxel/Biertan, served on the Mac at localhost:8083.
- 2026-12-19 later: map upscaled 2x with Real-ESRGAN x4plus (run on Alex's Mac, `Biertan/local_play/esr/`), stored 5440x3060, lossy import 0.92. Painting coordinates stay 2720x1530 (PW/PH); the level reads the picture's scale. Walk-behind pieces are baked by `tools/sig_city_occluders.py.txt` into `sprites/Scenes/sig_city/occ/` (rerun after changing OCCLUDERS). `src/` folders carry `.gdignore` so source pictures stay out of the export.
- Night on the painted map: `_light_painting()` tints the painting and the cut-outs by `ambient()`, and 20 lantern glows (GLOWS, additive) fade in after dusk. Butchers' Tower smoke mouths (SMOKE_MOUTHS) drift down into the yard. Wall-tower spires south and east of the ring street are walk-behind cut-outs. North-gate lane follows the real street. STORY PASS.
- Map now at 4x (10880x6120, Real-ESRGAN x4plus on the Mac), stored as 2x2 tiles in `sprites/Scenes/sig_city/tiles/` (lossy WebP 0.88, mipmaps, linear filtering, no texture repeat); occluders re-baked at 4x (`python3 tools/sig_city_occluders.py.txt <4x png>`). `sig_city.png` (2x) stays as the fallback. pck 80 MB. Basis/VRAM compression made the pck too big for GitHub's 100 MB file limit. STORY PASS.
- Butchers' yard objects: cellar door with the ox-head sign, hearth with cauldron, empty smoking hook with chained ladder, and the cellar grating are painted into the map (PixelLab inpaint on the 2720 painting, ESRGAN x4 on the Mac, blended into tiles tl/bl; patch + mask in `sig_city/src/yard_edit_*`). New sprites: `sig_salt_crate`, `sig_flour_prints`, `sig_lantern`. Town life: chimney smoke (CHIMNEYS), pigeons round the Clock Tower spire, passing flocks, bell and crows. STORY PASS.
- 2026-12-21: walkable street between the two west rows (behind the south row's roofs, cut-out `west_south_row`); roof bridge removed; ground behind the Clock Tower walkable. hillchurch is an empty church (phase 5) except on the wedding day (`HillChurch.wedding_day()`: fin_done, or FinQuest on with all three things ready). STORY PASS.
- 2026-12-21 later: painted square props (barrels, flower pots, stalls, café tables, bench) are solid (PROPS/POLYS_NO in the mask script); walkable under both big tree canopies (trunks solid); lane behind the Monastery Church; street behind its roof to the east ring; lane north from the square behind the orange row (cut-out `north_row`) to the north gate; west gate passage (cut-out `west_gate`). Notice board solid; the crow flies off when shooed (`crow_flies()`); folk_3 (Hans, too like Thomas) no longer used. STORY PASS.
- hillchurch is a painted interior (Nano Banana 2336x1752, `sprites/Scenes/hillchurch/`), ortho camera like Sighișoara; walls, altar, door stonework, pillar feet and pews are hidden blocks (PILLARS/PEWS in painting px); pillars and the door arch go see-through over the hunter; the hall darkens while the dead are up. Old Blender fittings (_glb) no longer placed. STORY PASS.
- Walkable ground grown under every roof that hides the far side of a street (`tools/sig_city_grow_under_roofs.py.txt`: 54 px south, 14 px sideways into roof-coloured pixels; town-wall coping and tower roofs excluded); each pocket gets an auto cut-out (`sig_city/occ/auto_*.png` + `auto.json`, exported via include_filter). Only one cut-out shows at a time (the largest fitting), so they never stack. Cut-outs are lossy 0.85: pck 84 MB. Order to rebuild: umask script -> union with old north lane -> grow script.
- Butchers' yard: wall gate painted open, salt crate (with the hole) and flour prints painted into the map (patch `src/yard2_*`); the crate/flour/lantern sprites are gone; a hidden block holds the painted crate. More streets: cobbles found by `tools/` detection added via `src/street_add.png`, lane behind the row north of the square (cut-out `north_west_row`). Mask rebuild steps: `tools/sig_city_mask_README.txt`. pck 84 MB. STORY PASS.
- Cellar is now three painted floors (Nano Banana pictures, ESRGAN 2x on the Mac, `sprites/Scenes/cellar/cellar{1,2,3}.png`, sources in `src/`): `cellar` (stairs, cold store with the hat theft, storeroom, smokehouse with swinging hams, hole down), `cellar2` (burrows: wine cellar, tunnels, cistern with rope bridge; the big fight, 19 spiriduși), `cellar3` (captain's hall: captain + guard, 5 more run in from the wall holes; old stair up comes out behind the salt crate in the yard, `sighisoara.crate_hole`). Shared base `scripts/core/painted_level.gd` (PaintedLevel: painting quad, walk mask -> wall blocks, see-through OCC pieces; `spot()` for arrivals). Walk masks `walk{1,2,3}.png` (430x242, 1 px = 6 painting px) from `tools/cellar_walk_masks.py.txt` (rects/polys for 1 and 3) and `tools/cellar2_walk_mask.py.txt` (brightness + fixes for the burrows). Painting scale SX 0.7. Quest pointer uses each floor's spots boss/down/out. Bot triggers must contain spot + (0,24). STORY PASS. pck 88 MB.
- Burrows (cellar2): a 'Stolen goods' pile in the spiral chamber (px 1230,795) gives +1 tincture, +8 coins once (flag sig_stash, handled in SigQuest.use). The layout checker's walker struggles in the organic tunnels; this spot passes.

## 2026-12-21 (evening): cellar played end to end by a fair bot
- `tests/fight.gd`: walks painted floors with the movement keys, fights, drinks, no god mode (`-- cellar sighisoara masher|careful "" 12000`). 8/8 runs finish, no falls, 40-76 hp left of 100, ~100 s. Damage is capped by the 0.55 s grace after each hit.
- `tests/walk_town.gd`: walks Sighișoara on foot to every prop, spot and street (99 places; only the shop counter itself is "not reached", he stands beside it). The story bot teleports, so it cannot see walking problems: run this after any mask change.
- `scripts/core/mask_walls.gd` (MaskWalls): smooth collision along the mask edge for painted levels and Sighișoara; the old cell boxes stay in `blocks` without shapes, for is_free() and the pathfinder.
- PaintedLevel.chase_dir(): enemies go round corners (AStarGrid2D); other levels still run straight at the hunter.
- Nobody is hurt during a dialogue (Player.hurt) and plain enemies wait. Exits entered on the rim during a dialogue fire afterwards. The E that raises the hunter no longer uses what lay beside him.
- walk2.png widened (`tools/cellar2_widen.py.txt`), town mask: mouth of the north lane.
- Falling on any cellar floor: he wakes in the Butchers' Tower yard at the cellar door (Alex's choice; `G.CELLARS`, `sighisoara.yard_spot()`). The floors refill.

## 2026-12-22
- Cellar pictures: painted in the manner of the town (black outlines, stepped shading, same pixel size on screen): `tools/cellar_town_style.py.txt`. A chunky pixel-art version was tried and dropped for not matching the town (`tools/cellar_pixel_art.md`).
- Sighișoara streets: whole ground is one piece (see step 6 in `tools/sig_city_mask_README.txt`). The earlier "99 places reached" was wrong: the test snapped goals to the nearest reachable cell; it now reports ground that is cut off. OCC_ALPHA 0.62.
- Church on the Hill: walking into the doorway leads out (there was nothing behind the door, he walked off the map).
- Recap story card only when the hunter leaves the place for another village, not for its church, cellar or house (`level_loader.gd` side_door).

## 2026-12-22: Viscri and Casa Vlad Dracul are painted maps
- `viscri.gd` (PaintedLevel, 2576x1449 px, SX 1.6 as in Sighișoara): picture finished by `tools/viscri_town_style.py.txt`, walk mask and cut-outs by `tools/viscri_mask_and_cutouts.py.txt` (polygons in px; pockets he cannot reach are closed). The generated village is in `tools/old_levels/`. `draculhouse.gd` (2336x1752 px, SX 0.6): `tools/draculhouse_art.py.txt`.
- PaintedLevel: `occ_dir` (baked cut-outs + occ.json, listed in export include_filter), `by_hour` (picture follows ambient light), `smokes`, `glows`.
- No mist on painted maps: at alpha 0.035 it showed as pale squares. Viscri has falling leaves, the house dust.
- Export leaves out sig_town, the 2x sig_city.png fallback, old sig_* pictures and sketches: pck 83-84 MB (limit 100).
- `tests/walk_town.gd -- viscri|draculhouse` walks any painted level. Viscri 274 places, house 91, all reached. STORY PASS.
- Still to paint: Viscri crypt and church inside, then Criț and the other villages.

- Behind a painted building a figure turns to a dark shadow (`scripts/core/behind.gd`, used by PixelFigure): cover is sampled against the baked cut-outs in `_occ` (entries with `shade` and `rect`); the cut-out is 93% solid over his legs and 50% when he is wholly behind. Works for the hunter, Azorel, villagers and enemies in Viscri, the Dracul house and Sighișoara.

- 2026-12-25 (Claude): The whole interface is now a printed page (STYLE 18): title, chapters, HUD, dialogue, prompts, loading, road map, town maps, journal, bestiary, story cards, ending. `sprites/UI/print/`, `scripts/ui/print_page.gd`, fonts BiertanTextura/BiertanText. Bestiary is 16 `.tres` resources; the red "what helps" line appears after meeting the thing (`met_*` set in enemy.gd, or `seen_*`). STORY PASS. Not deployed. Next: Sighișoara square (STYLE 19) when the owner's pictures come; engine fixes listed there.

- 2026-12-25 (Claude): The owner rejected every generated empty square as AI slop. Trial: ground drawn by rule (`tools/sig_square_ground.py.txt`, input `sig_city/src/square_clean.png`): trodden earth, one paved street with even rows, door-stones along the houses, grass only where nobody walks, one hard shadow. Sample sent, waiting for his yes; not in the game.

- 2026-12-26 (Claude): The Krita stall drawn from my box sketch was rejected as AI slop. Props now come from PixelLab `create_image_pro_from_style` with `.ai/style/people160.png` (raw GitHub URL) as the style image, 160 px, 4 candidates for 15 generations. Eight stalls for Thomas in `.ai/style/thomas_stall_1..8.png`; waiting for the owner to pick. Code audit done the same day, six confirmed faults, nothing fixed yet: world goes on during MAP/STORY; blade faces walking direction instead of mouse; no autosave in gorge, vineyard, forest, tunnel, hillchurch; new game and chapters overwrite the save; an enemy can die twice; 0 coins/tinctures load as 20/1.

- 2026-12-26 (Claude): The owner wants the props finished in KRITA. Workflow: PixelLab draft in the characters' style, split into layers as .ora (`tools/stall_layers.py.txt`), then repainted part by part in Krita by Antigravity and by him (`.ai/prompts/krita_props.md`). Never again a prompt that builds a prop from coordinates.

- 2026-12-26 (Claude): 3D IS THE WAY for towns now. Blender runs here (`pip install --break-system-packages bpy==5.2.6 OpenEXR`, python 3.13). `tools/blender/sighisoara_corner.py.txt` builds three real Sighișoara houses, well and street from code (every tile and stone is geometry), renders orthographic 30 deg / yaw 45 deg at 39.6 px per metre = the size of the sprites; `pixel_pass.py.txt` makes flat tones, ink outlines, and sets the sprites in by depth. Nothing is in the game yet.

## 26 Dec, later: Blender houses dressed in PixelLab textures
- Houses made tidy (no fallen plaster, small sag, no missing tiles). `.ai/style/tex/` holds the PixelLab textures (made in the style of people160.png) and the two redrawn houses.
- Order: tools/blender/sighisoara_corner.py.txt (render: colour, depth, normal, index, diffuse colour + objs.json), textures.py.txt (grows seamless sheets), dress_pixellab.py.txt (`dress.py .5 out.png`: one texel per screen pixel in house coordinates, light in four steps, ink lines, people by depth).
- Not in the game yet; waiting for his verdict. The web viewer still shows the older model.

## 26 Dec, afternoon: the whole citadel in Blender, on a plan of slots
- `tools/blender/town/`: slots.py (the plan: every house = two front feet in points of the old 2720 map, depth, heights, options), lib.py (house(), openings, dormers, ivy; each corner carries texel + material), tower.py (Clock Tower after the owner's Gemini picture), town.py (everything in ONE scene; `town.py all [11 12 ..]` renders sheets 4x3), dress.py (texels, light in steps, ink), stitch.py, folk.py (test people by depth), ground_plan.py (class.png: 0 grass 1 earth 2 street 3 bed). Work folder was /tmp/w/town; needs tex/, T_stone.png, T_wood.png, T_roof.png from .ai/style/tex.
- Result `.ai/style/town/city.png`, 5440x3060, no people. Scale: 1 px of picture = 1 px of a character sprite; old map point x2 = new pixel. A house is therefore twice as large against the hunter as in the game today.
- Slots and streets were moved a little against the old map (south row lower, north lane), so walk_mask.png must be redone from the plan. Depth per sheet (tile_*_z.npy) can give the occluders.
- NOT in the game, not deployed. Waiting for the owner's word.

## 26 Dec, evening: the modelled maps are IN THE GAME
- Sighișoara (`sighisoara.gd`, now a PaintedLevel) is the modelled citadel, 5440x3060, K 1.025 map units per picture px (one picture px = one px of a figure). `PaintedLevel.crisp`: pixel-true shader (`sharp_picture`, `sharp_cutout`), cut-outs from `occ.json` set in DEPTH at their foot line, so they cover everybody behind and nobody in front; no veil, no ACES, no glow over them. `export.py` writes walk mask, cut-outs, tiles, chimneys. Clock Tower: the wheel of the seven days (`wheel.png`, 28 frames) turns when the bell strikes. Level loads in 1.5 s (was 6.7).
- Walls: no random blotches (owner: "petele se vad aleatoriu"): one coat of lime, rain marks only under sills and eaves, damp at the foot.
- Children (`npc_child`) stand 0.64 m tall in the figure table, half a man.
- Butchers' cellar, three floors from scratch: `clib.py` (cut-open rooms, lamps), `cellar1..3.py`, `cexport.py`. Light in steps, `dress.py --cave`. Level scripts keep the numbers of the old drawings through `to_picture()`.
- HUD in play is `scripts/ui/pixel_hud.gd`: small canvas of whole pixels (wood, iron, blood, Gothic letters without smoothing), portraits cut from the figures. Printed pages (title, map, journal, cards) stay PrintPage.
- STORY PASS, walk tests 0 unreachable. NOT deployed.

## 26 Dec, night: Viscri and its dungeon modelled too, IN THE GAME
- Viscri (`viscri.gd`): `vis_ground.py` (vclass.png: 0 grass 1 earth 3 bed 4 water 5 bank) -> `viscri.py` (12 sheets) -> `vstitch.py` -> `vexport.py`. 5152x2898, K 1.025. Places in the script are plan points, `at()` doubles them. Houses: gable to the street with half-hipped roof (`jerkin=`), arched gates between, ring wall with five towers.
- Under the churchyard (`crypt.gd`, now a PaintedLevel): `crypt.py` -> `dress.py --cave` -> `cexport.py`. Sexton's store with two coffins, bell chamber with barred niches and a ring of candles, barber surgeon's room, Matei's cell, tunnel. New things to look at: coffin, slab, tally (VisQuest.use). `viscri.gd.crypt_spot()` is where he comes up, whatever level the game was loaded in.
- STORY PASS; walk tests 0 unreachable (Matei's own body aside). NOT deployed.

## 27 Dec: the village kit, Criț and its forest, the pictures in packs of their own
- `tools/blender/town/vkit.py`: everything viscri.py was built with, for any village (saxon houses, gates, keeps, ring walls, crosses, haystacks, `forest()`, `render(name)`). A village = `<name>_ground.py` (class map; 6 leaf litter, 7 litter too thick to walk) + `<name>.py`, then `kstitch.py <name> [rows]`, `kexport.py <name> x,y [rows]`, `tools/import_scene.sh <name>`.
- Game side: `ModelledVillage` (scripts/core/modelled_village.gd): `lay(name)`, `at(x, y)` in plan points, `area()`, `lit()`, `smoking()`, `arrive_flag`. `crit.gd` and `critforest.gd` use it.
- PACKS: the big pictures are no longer in index.pck (GitHub refuses files over 100 MB). `ScenePacks` fetches `scene_<name>.pck` the first time and one place ahead. A new modelled place must be added to `ScenePacks.OF/HOLDS/AHEAD` and to `exclude_filter`. Always build with `tools/export_web.sh`.
- Viscri: he hides in the modelled haystack by the barn (`hide_hunter`, `hay_peep`), no second haystack appears.
- Saschiz (`saschiz.gd`) and the giants' fortress (`uriasi.gd`) are modelled and in the game too; pack `scene_saschiz.pck`. Kit got `cart`, `pot`, `ruin`, `vines`, `stack`, `keep(rk=GLAZED)`; ground class 8 = dark earth he can walk on.
- STORY PASS, walk tests of Viscri, Criț, the Criț forest, Saschiz and the fortress: 0 unreachable. NOT deployed (live is 22 Dec).
- Next in the row, still the old block-built levels: sapartoc, apold (+church), cris (+forest), malancrav (+crypt), richisvillage (+forest, ieleridge), biertanfort, sacristy, gorge, vineyard, forest, tunnel; and the small church halls.

## 28 Dec, 15:40: bestiary pictures done, DEPLOYED
- Saint Friday = old photograph (`bestiary_prints.py.txt`, threshold -1 = photograph). Iele = painting cut again stroke by stroke (`bestiary_burin.py.txt`). Painter and photographer unknown, see CREDITS.md. fig_*.png need mipmaps on, or thin lines turn jagged on the page.
- 28 Dec, after the deploy: "Q heal" on the keys row; at 40% health or less with a tincture left the flask hops and shows "Q heal" (`pixel_hud.gd thirsty()`, test `?level=cellar3&flags=test_hurt,sig_cellar`). DEPLOYED 28 Dec 18:20. PARKED by the owner, too complex for a simple game: cooking with buffs, inventory, crafting, holy water.

## 28 Dec, 22:30: loading and memory (old machines froze)
- NOT deployed yet; STORY PASS, all tests pass.
- **Cause of the freezing:** Godot's web build unpacks a whole tune to raw sound (62 MB) each time it starts, copies it and never frees it: 15 places in a row = 2.9 GB. Long recordings now go through `scripts/core/tape.gd` (class Tape) and are played by the page (`tools/web_shell.html`, `biertanTape`) from `build/web/sound/`. NEVER give music, beds or voices to an AudioStreamPlayer on the web. Same tour now: 0.9 GB.
- One pack a level (`ScenePacks.HOLDS`), fetched by the page (`biertanPack`), let go when he has left (`_tidy`; it keeps the last place and the next ones). Pictures are lossless webp without mipmaps (`tools/scene_webp.py.txt`, run by export_web.sh; `ScenePacks.picture()` makes the mipmaps). Village pictures come in 640 px pieces laid round the hunter (`PaintedLevel._lay_near`). Quality is the same: the owner refused smaller pictures.
- `scene_book.pck` = bestiary, map and loading drawings, photographs; `BestiaryEntry.engraving` is now a path.
- The picture is NEVER drawn with fewer points on slow machines: the owner refused it (29 Dec).
- Checks: `node tests/sweep/weigh.js "level=stana&fast=1&tour=viscri,crit,..."` (downloads, memory, holes in the picture). `build/.gdignore` must exist, or the export swallows its own output.


## 3D trial (2 Jan 2027): godot3d/
Separate Godot project; the 2D game is untouched and nothing of this is live. Third person, the hunter and the town only.
His words: no alchemy table like Kingdom Come's (it was built and taken out), only the character and the town for now.
- tools/town3d.py (town.glb, from the 2D town builder, needs /tmp/w/town), tools/human.py (hunter.glb), tools/trees3d.py, tools/glbw.py. Sources in CREDITS.md.
- ?at=x,z,yaw,pitch[,y,turn of the body,distance] stands him somewhere for a picture.
- People: python3 tools/human.py hunter|old_man|stout_man|young_man|woman|old_woman (about 2-4 minutes each, one at a time). crook() in town3d.py bends the houses.
- Known: sacks are still angular; speed never measured on a real graphics card; about 145 MB to download.
- Night fight (2 Jan 2027): E at the tree in the square -> midnight. scripts/battle.gd (waves, bell, braziers, dawn), foe.gd (strigoi, strigoi mort), sword.gd, sound.gd; hunter.gd "the fight". Same rule as in 2D: steel skids off the strigoi mort until the bell pins him (here the clock strikes by itself every 13 s). Figures: tools/human.py strigoi | mort.
- Tests: tools/fight_test.gd (plays itself), night_test.gd (tree, death, morning), fight_shots.gd (pictures at chosen moments), fight_film.gd (film, about 1 s a frame here). In the browser: ?fight=1. Mouse and keys in a real fight were not tried by hand.
- Costumes in detail (2 Jan 2027): tools/stitch.py makes the embroidery (strip_*, back_*); human.py lays it on the vest as m_trim and m_motif, and adds buckles, garlic, stakes, pouch, shoe cords, single hairs (moustache, brows), claws, pointed ears. tools/portrait.gd takes studio pictures of anybody. Target for the hunter: godot/sprites/Folk/hunter.png.
- The strigoi fight like vampires: dart and stop low to the ground, leap (state coil -> leap), hop back from a blow (sees()); the lord turns to smoke and stands behind him (fade). The self-playing test wins about half its nights.
- LIVE since 2 Jan 2027: https://roveraxel.github.io/Biertan/3d/ . Publish with godot3d/tools/deploy3d.sh (only when he says so); tools/pack_web.py cuts index.pck in 48 MB pieces and the page joins them. godot/tools/deploy.sh now leaves 3d/ alone.
