# Spoilsight

[![CI](https://github.com/Langmans/Spoilsight/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Spoilsight/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
![WoW Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20(11509)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Shows the loot of the dungeon boss you are near, marked for your class and specs.

## Development

- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).
