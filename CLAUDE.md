# Dino Tag
Hide-and-seek tag for Meta Quest (APK) and Windows PCs (mouse and keyboard), playing together on local wifi. Godot 4.7.2, up to 6 players (people and CPU, host picks 2 to 6) plus a CPU seeker.

- **Build:** `./tools/build.sh` → `DinoTag.apk` and `DinoTag-Windows.exe` (add `quest` or `windows` for just one). Builds in `~/Library/Caches/dinotag-build` with a private Godot clone. Raise `version/code` in `export_presets.cfg` for each release.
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
- **Maps:** `scripts/land.gd` runs all three (jungle, volcano, frost). `art/maps.py -- volcano|frost [sky]` bakes the newer two using pieces of `art/world.py`, so keep that file's comment markers. Then `tools/make_models.gd -- volcano`. `--tour=folder` pictures and compares them, `--map=0..3` picks one (3 is random). Bake one at a time: two run out of memory.
- **Levels and skins:** XP amounts, level sizes and pattern darkness are in `scripts/skins.gd`; patterns are drawn by `art/skins.py`. `--skins=folder` checks and pictures them. XP is only saved on the device.
- **After a round:** the winner shows for `WON_SECS` in `scripts/main.gd`, then the scores.
- **Art:** `art/dinos.py` and `art/world.py` run in Blender → `art/out` → `tools/make_models.gd` → `assets`. Sounds: `tools/make_sounds.py`. Lighting is baked; nothing uses real-time lights.
- **Test on the Mac:** `godot --xr-mode off --path . -- <flags>`. `--rules` (who can tag whom, and mouse swipes), `--solo=hide --bots=3 --auto --rounds=6` with `--headless --fixed-fps 30` (seeker win rate, should be about 70%), `--host --auto --log --start=8` with `--find --auto --log` in other windows (wifi), `--shots=folder` (pictures).
