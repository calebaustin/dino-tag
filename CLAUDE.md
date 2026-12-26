# Dino Tag
Hide-and-seek tag for Meta Quest (APK) and Windows PCs (mouse and keyboard), playing together on local wifi. Godot 4.7.2, up to 4 people plus a CPU seeker.

- **Build:** `./tools/build.sh` → `DinoTag.apk` and `DinoTag-Windows.exe` (add `quest` or `windows` for just one). Builds in `~/Library/Caches/dinotag-build` with a private Godot clone. Raise `version/code` in `export_presets.cfg` for each release.
- **Keep `signing/` safe and never publish it.** Without that key, new versions can't install over old ones.
- **Changing any `@rpc` function breaks play with older versions,** so everyone then has to update.
- **Tuning:** dino numbers in `scripts/species.gd`; CPU difficulty is `LEVEL` in `scripts/bot.gd`; round and hide times at the top of `scripts/main.gd`.
- **Movement and sound:** `--moves` measures starting, stopping, stairs and wifi smoothness. Noise levels are `LOUD` and `_listen` in `scripts/dino.gd`; the ring is `scripts/sound_ring.gd`.
- **Jumps:** poses are in `scripts/dino_model.gd` (`prep`, `rise`, `land`), heights are `JUMP` in `scripts/dino.gd`. `--jumps=folder` pictures every stage.
- **Logo and icon:** `art/logo.py`, then crop into `assets/logo.png` and `icon.png`.
- **Releases:** public at github.com/calebaustin/dino-tag; attach both builds to each release.
- **Art:** `art/dinos.py` and `art/world.py` run in Blender → `art/out` → `tools/make_models.gd` → `assets`. Sounds: `tools/make_sounds.py`. Lighting is baked; nothing uses real-time lights.
- **Test on the Mac:** `godot --xr-mode off --path . -- <flags>`. `--rules` (who can tag whom, and mouse swipes), `--solo=hide --bots=3 --auto --rounds=6` with `--headless --fixed-fps 30` (seeker win rate, should be about 70%), `--host --auto --log --start=8` with `--find --auto --log` in other windows (wifi), `--shots=folder` (pictures).
