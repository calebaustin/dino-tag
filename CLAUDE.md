# Dino Tag
Hide-and-seek tag and races for Meta Quest (APK) and Windows PCs (mouse and keyboard), playing together on local wifi. Godot 4.7.2, up to 6 players (people and CPU, host picks 2 to 6) plus a CPU seeker.

- **Build:** `./tools/build.sh` → `DinoTag.apk` and `DinoTag-Windows.exe` (add `quest` or `windows` for just one, or `store` for `DinoTag-Store.apk`, which has no updater and no install permission). Builds in `~/Library/Caches/dinotag-build` with a private Godot clone. Raise `version/code` in `export_presets.cfg` for each release.
- **Keep `signing/` safe and never publish it.** Without that key, new versions can't install over old ones.
- **Changing any `@rpc` function breaks play with older versions,** so everyone then has to update. When that happens, raise `PROTO` in `scripts/finder.gd` and add the old number to `OLDER`.
- **Tuning:** dino numbers in `scripts/species.gd`; CPU difficulty is `LEVEL` in `scripts/bot.gd`; round and hide times at the top of `scripts/main.gd`.
- **Movement and sound:** `--moves` measures starting, stopping, stairs and wifi smoothness. Noise levels are `LOUD` and `_listen` in `scripts/dino.gd`; the ring is `scripts/sound_ring.gd`.
- **Jumps:** poses are in `scripts/dino_model.gd` (`prep`, `rise`, `land`), heights are `JUMP` in `scripts/dino.gd`. `--jumps=folder` pictures every stage.
- **Signature moves:** numbers are at the bottom of `scripts/species.gd`, logic is `_held_moves` and `_crash_check` in `scripts/dino.gd`. `--abilities=folder --fixed-fps 72` measures and pictures them (put `--fixed-fps` before the `--`).
- **Voice:** `scripts/voice.gd` (microphone, talk detection, playback); who hears whom is `same_team` in `scripts/main.gd`. The microphone never opens on the Mac: test with `--talk=speech.wav` (16 kHz mono, made with `say`), and `--voicetest` checks quality.
- **Finding games:** `scripts/finder.gd`. `--nettest` checks addresses and codes, `--code=4.37` joins by code.
- **Exploring between rounds:** `_roaming` in `scripts/main.gd`. Test with `--roamhost --roamtest` and `--roamtest` in another window.
- **Updates:** `scripts/updater.gd` reads the latest GitHub release, so tags must look like `v1.7`, files must keep the names `DinoTag.apk` and `DinoTag-Windows.exe`, and `version/code` must go up. Test with `tools/fake_github.py` running and `--updatetest=folder`. A Meta store or release channel build must drop `REQUEST_INSTALL_PACKAGES` from `permissions/custom_permissions`.
- **Logo and icon:** `assets/icon_back.png` and `icon_front.png` are the Quest's layered version. `art/logo.py`, then crop into `assets/logo.png` and `icon.png`.
- **Releases:** public at github.com/calebaustin/dino-tag; attach both builds to each release.
- **Races:** `game` in `scripts/main.gd` is tag, same dino or wild. The host works out the course (`_course`), everyone reports their own gates (`_gate`). Wild race speeds are `EVEN` in `scripts/trial.gd`. Test with `--solo=hide --bots=5 --auto --rounds=3 --race=1|2 --sp=0..3 --map=0..3`.
- **Time trials:** `scripts/trial.gd`. Medal times come from `PAR`: after changing a map or dino speeds, run `--trialtest --map=N --sp=N` and copy the numbers in.
- **Online trial:** `scripts/relay.gd` and the server in `online/` (Cloudflare). It's off until `online.json` holds a `wss://` address. Test with `npx wrangler dev --local --port 8799` and `--relay=ws://localhost:8799 --meet=host|CODE --auto --log`.
- **Locker:** unlock lists are in `scripts/skins.gd`, hat positions in `scripts/gear.gd` (`--gear=folder` pictures them), menu themes in `scripts/panel.gd`. `--pages=folder` pictures the newer menus.
- **Meta store:** the plan and listing are in `store/` (not published). `--store=folder` makes the pictures at Meta's sizes.
- **Maps:** `scripts/land.gd` runs all four (jungle, volcano, frost, bedroom); the bedroom is baked by `art/bedroom.py`, and its raised places and ways up are in its json. `art/maps.py -- volcano|frost [sky]` bakes the newer two using pieces of `art/world.py`, so keep that file's comment markers. Then `tools/make_models.gd -- volcano`. `--tour=folder` pictures and compares them, `--map=0..4` picks one (4 is random). Bake one at a time: two run out of memory.
- **Levels and skins:** XP amounts, level sizes and pattern darkness are in `scripts/skins.gd`; patterns are drawn by `art/skins.py`. `--skins=folder` checks and pictures them. XP is only saved on the device.
- **After a round:** the winner shows for `WON_SECS` in `scripts/main.gd`, then the scores.
- **Art:** `art/dinos.py` and `art/world.py` run in Blender → `art/out` → `tools/make_models.gd` → `assets`. Sounds: `tools/make_sounds.py`, and dino voices `tools/make_voices.py` (run in Blender). Lighting is baked; nothing uses real-time lights.
- **Test on the Mac:** `godot --xr-mode off --path . -- <flags>`. `--rules` (who can tag whom, and mouse swipes), `--solo=hide --bots=3 --auto --rounds=6` with `--headless --fixed-fps 30` (seeker win rate, should be about 70%), `--host --auto --log --start=8` with `--find --auto --log` in other windows (wifi), `--shots=folder` (pictures).
