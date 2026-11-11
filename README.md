# Rulers of the Mind

Personality and autonomy for followers: each companion gets traits that
shape what they say and how they act on their own.

**Status: early development.** Nothing here is released yet.

## License

No license has been chosen yet. One will be added before the first outside
contribution is accepted.

## What is in this repository, and what is not

```
Scripts/Source/     Papyrus source (.psc)
Config/             versioned data the scripts mirror (traits, build, craft recipes)
SKSE/Plugins/StorageUtilData/   data the game reads at run time (RotM_Profiles.json)
plugin-skse/        SKSE plugin source (C++), when the project has one
```

**Versioned data.** `Config/*.json` is the canonical table and the Papyrus
scripts carry a mirror of it in code; the two are compared item by item by a
development tool that lives in the private repository, so data and code cannot
disagree silently. `RotM_Traits.json` holds the 20 trait poles,
`RotM_Build.json` the class-to-perk table and the per-pole criterion (the trait
decides **how** to choose, the NPC record decides the class), and
`RotM_Craft.json` the smelt/breakdown/temper recipes. `RotM_Profiles.json` is not a
mirror: the game reads it (through PapyrusUtil `JsonUtil`) and it lists, per
follower, the poles that follower may or may not draw. Anyone can add an object
to its `profiles` array for a follower of their own.

**This repository holds the source of what players receive.** The development
records - design notes, phase logs, decision history - and the development
tools live in a separate private repository, on purpose.

## Exclusion keyword - `RotM_NoPersonality`

Any actor that carries the keyword `RotM_NoPersonality` receives no traits at all: `RotM_Derive.DeriveForActor` returns an empty array. The keyword is public, so any mod may distribute it to its own followers to opt them out.

- **FormID:** `0x000800` in `RulersOfTheMind.esl`. If the plugin or the form is not found, the derivation behaves as if the keyword were absent.
- **Effect:** derivation returns empty - no poles, no housecarl override. See `Scripts/Source/RotM_Derive.psc`, `HasNoPersonality` and `DeriveForActor`.

## Building

See [DEVELOPMENT.md](DEVELOPMENT.md).

## Contributing

Issues and patches are welcome. Because the development history lives
elsewhere, a pull request is judged on the code alone - explain the why in the
description rather than assuming shared context.
