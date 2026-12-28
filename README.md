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

The [CurseForge beta workflow](.github/workflows/curseforge.yml) tests and packages changes on pushes to `main` and stores a private ZIP in GitHub Actions. The file version and title include the workflow run number and commit. The workflow uses the top version section of [CHANGELOG.md](CHANGELOG.md).

Batch routine changes into a single beta. When the batch is ready, run **CurseForge beta** from the Actions tab on `main` and enable **Upload a scheduled beta or an urgent hotfix to CurseForge**. Use the same switch to ship an urgent fix separately. Leave the switch off for a private test build.

Uploads require the repository Actions secret `CF_API_KEY` with an [author upload token](https://support.curseforge.com/en/support/solutions/articles/9000197321-curseforge-upload-api) for project 1911893. After CurseForge approval, publish the uploaded beta from the project's Files tab.

When switching WoW Forever client versions, update both the addon's `Interface` value and the workflow's `WOW_VERSION` setting. The upload step resolves the configured version against CurseForge before sending the file.
