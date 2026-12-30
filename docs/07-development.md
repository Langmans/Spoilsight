# Development

## Setup and checks

The tests run on Lua 5.1, the version WoW runs, with
[busted](https://lunarmodules.github.io/busted/) and
[luacov](https://lunarmodules.github.io/luacov/), pinned in `addon-dev-1.rockspec`.

On Windows, once: `tests\setup-lua.ps1` builds Lua and puts LuaRocks, the test tools and
StyLua in `.lua\` (gitignored). It needs Visual Studio's C++ build tools. Elsewhere:
Lua 5.1, LuaRocks, `luarocks install --only-deps addon-dev-1.rockspec`, and StyLua.

Everything runs through `tests/check.lua` from the repository root, with
`.lua\bin\lua.exe` on Windows:

| Command | What it does |
|---|---|
| `lua tests/check.lua` | lint, then the tests with the coverage check |
| `lua tests/check.lua test` | the tests; extra arguments go to busted, as `--filter=portrait` |
| `lua tests/check.lua lint` | StyLua's format check, then WoW Lua LS |
| `lua tests/check.lua format` | formats all Lua |
| `lua tests/check.lua libs` | fetches `Libs\` from the externals in `.pkgmeta` |

Line coverage and type coverage are both held at 100%. A partial run with `--filter` is
not held to the line coverage. A new folder with code has to be added to `.luacov`,
twice: in `include` and in `includeuntestedfiles`. Without that its lines are not
counted at all.

## How the tests work

`tests/helper.lua` reads the `.toc` files the way the client does, every `.xml` expanded.
`NewClient(opts)` in `tests/wow.lua` is a simulated client: it resets the game's globals
and loads every file in that order, the real Ace3 included. `opts.era` makes it Classic
Era; `opts.dev` also runs the `--@debug@` blocks. A spec makes a client per test, so
tests share nothing.

The other addons are stand-ins, in the shape those leave their data:
`tests/loot_addons.lua` for the loot sources, the others in the specs that use them.

`CLIENTS` has both clients, for a spec that should hold on each.

## Tests in the game

What the simulated client only assumes about the real one is in `InGame\Tests.lua`:
that the calls exist and what they give. With the addon WoWUnit installed they run at
login, in a copy straight from the repository. `tests/ingame_spec.lua` runs the same tests on the
simulated client, so a red one in the game points at the client.

## Screenshots while testing

In a copy straight from the repository, General → Development has **Dev screenshots**,
off at first. On, each kind of moment gets one screenshot in the game's `Screenshots`
folder, the first time it happens, after a grey line in chat that says which: the options
window, the one-line window, a boss's loot, the list of bosses, the list of dungeons, a
roll. The button below it forgets which were taken. `Core\Dev.lua`.

## The log

`Addon.Log(category, text, problem)` writes to the addon _DebugLog when that is installed,
in a tab named after Spoilsight, else nowhere. With a `problem` the line is a warning. Every
adapter that breaks ends up there.

## The quests that items start

`Data\StartQuests.lua` is generated from the game's own item table. After a patch:

1. Download `ItemSparse` of each client as CSV from wago.tools, to
   `../.spelldata/<product>/<build>/ItemSparse.csv` beside the repository.
2. Run the script with both builds:

   ```
   lua tools/start-quests.lua wowf/1.60.1.70755 wow_classic_era/1.15.9.70576
   ```

## Libraries

Ace3, LibDataBroker-1.1, LibDBIcon-1.0, LibSharedMedia-3.0, our own LibTakeYourPick-1.0,
LibElvLook-1.0 and LibAskAround-1.0, and LibSpecialization (Forever only, so in that
`.toc` and not in `embeds.xml`), as externals in `.pkgmeta`, each pinned to a commit
or a tag. LibDBIcon only lives in CurseForge's svn; no svn client is needed for it.
`tests/check.lua libs` and the packager fetch the same ones, so the tests and a release
run the same code.

LibForeverLoot is the loot of WoW: Forever, also only in that `.toc`. It has new data nearly
every day, so `.github/workflows/library.yml` looks for a new release once a day and runs all
checks with it. When they pass it commits the new tag to `.pkgmeta`; when they fail it opens an
issue and the old version stays. Players get the new data with the next release of Spoilsight.
`tests/foreverlib_spec.lua` tests the real library; in the other specs a stand-in takes its
place (`tests/loot_addons.lua`).

## CI and releases

`.github/workflows/ci.yml` runs `lua tests/check.lua` on every push and pull request; the
test report and the coverage are with the run. Pushing a tag runs `release.yml`: the same
checks, then BigWigsMods/packager, which builds the zip with Ace3 in it and attaches it to
a GitHub release. It uploads to CurseForge once the `.toc` has a project ID and the
repository a `CF_API_KEY` secret.

## Playing the repository's copy

Give the client's AddOns folder a git worktree on a local branch:

```bash
git worktree add -b wow-forever "<WoW>/_forever_/Interface/AddOns/Spoilsight" main
```

A worktree has no `Libs\`: copy that folder in once. To bring it up to date:

```bash
git -C "<WoW>/_forever_/Interface/AddOns/Spoilsight" merge --ff-only main
```

Then `/reload`, or restart the game when a file was added.
