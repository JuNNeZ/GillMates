# GillMates

A living pixel aquarium filled with your real catches in WoW Forever. Open it with `/gillmates`. The CurseForge project is [GillMates: Your Catch Comes Alive](https://www.curseforge.com/wow/addons/gillmates-your-catch-comes-alive).

## Build and test

Run these commands from the repository root with Python 3 and Lua 5.1 installed.

```sh
lua5.1 tests/mega-proportions.lua
python3 Tools/package.py
```

The ZIP is created in `dist/`. The project is distributed under [All Rights Reserved](GillMates/LICENSE.txt).

## CurseForge betas

The [CurseForge beta workflow](.github/workflows/curseforge.yml) builds changes to the addon on pushes to `main`. The file version and title include the workflow run number and commit. The workflow uses the top version section of [CHANGELOG.md](CHANGELOG.md).

Set the repository Actions secret `CF_API_KEY` to an [author upload token](https://support.curseforge.com/en/support/solutions/articles/9000197321-curseforge-upload-api) with access to CurseForge project 1911893. Until the secret is present, the workflow builds a downloadable private artifact and skips CurseForge. Manual runs can build without uploading. After CurseForge approval, publish the uploaded beta from the project's Files tab.

When switching WoW Forever client versions, update both the addon's `Interface` value and the workflow's `WOW_VERSION` setting. The upload step resolves the configured version against CurseForge before sending the file.
