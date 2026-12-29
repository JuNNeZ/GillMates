# GillMates

A living pixel aquarium filled with your real catches in WoW Forever. Open it with `/gillmates`. The CurseForge project is [GillMates: Your Catch Comes Alive](https://www.curseforge.com/wow/addons/gillmates-your-catch-comes-alive).

## Build and test

Run these commands from the repository root with Python 3 and Lua 5.1 installed.

```sh
lua5.1 tests/mega-proportions.lua
python3 Tools/package.py
```

The ZIP is created in `dist/`. The project is distributed under [All Rights Reserved](GillMates/LICENSE.txt).

## Pictures and languages

Never edit these files by hand. They are generated:

- `GillMates/Media/*.tga` and `GillMates/Billeder.lua`: draw in `Source/art/index.html`, then run `node Source/art/build.js`.
- `GillMates/Media/Nyfisk*.tga` and `GillMates/Fiskeformer.lua`: the fish in natural colours. `Farvefisk*.tga` and `Farveformer.lua` hold the same fish as layers the skins colour. Edit the drawing scripts in `Source/pixelfish/drawings`, or the growth, trophies and markings in `Source/pixelfish/grow.py`, then run `python Source/pixelfish/build.py` with Pillow, numpy and Lua 5.1 installed. It starts from the fish in `Billeder.lua`, so run it again when those change.
- `Source/comic` holds the comic-style trial from 1.2.0. The addon no longer uses it.
- `GillMates/Sprog.lua`: a new text needs its English line at the end of `Source/text/keys.txt` and one line at the end of every list in `Source/text/languages`. Then run `python Source/text/build.py`. `traditional.py` makes the Traditional Chinese list from the simplified one on Windows.

`tests/translations.lua` fails when a text is missing in a language.

Use `/gillmates megasprites` to watch one sample fish of every species in Megaquarium. The preview is separate from your collection and weekly views.

## CurseForge betas

The [CurseForge beta workflow](.github/workflows/curseforge.yml) tests and packages changes on pushes to `main` and stores a private ZIP in GitHub Actions. The file version and title include the workflow run number and commit. The workflow uses the top version section of [CHANGELOG.md](CHANGELOG.md).

Batch routine changes into a single beta. When the batch is ready, run **CurseForge beta** from the Actions tab on `main` and enable **Upload a scheduled beta or an urgent hotfix to CurseForge**. Use the same switch to ship an urgent fix separately. Leave the switch off for a private test build.

Uploads require the repository Actions secret `CF_API_KEY` with an [author upload token](https://support.curseforge.com/en/support/solutions/articles/9000197321-curseforge-upload-api) for project 1911893. After CurseForge approval, publish the uploaded beta from the project's Files tab.

When switching WoW Forever client versions, update both the addon's `Interface` value and the workflow's `WOW_VERSION` setting. The upload step resolves the configured version against CurseForge before sending the file.
