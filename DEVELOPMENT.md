# Building Rulers of the Mind

This repository holds source only. Building it produces the files a release
archive carries; it does not produce an installed mod on its own.

## Papyrus

`Scripts/Source/*.psc` compiles with the Papyrus compiler that ships with the
Creation Kit. Besides this repository's source folder, the compiler needs the
script sources of everything these scripts extend or call, and none of them are
redistributable here:

| Import | Why |
|---|---|
| `<this repo>\Scripts\Source` | this project's scripts |
| `<Skyrim>\Data\Scripts\Source` or `<Skyrim>\Data\Source\Scripts` | vanilla and SKSE script sources |
| SkyUI, PapyrusUtil SE, powerofthree's Papyrus Extender, Lodestone | script sources of the frameworks the scripts call |

```
PapyrusCompiler.exe <script or folder> ^
  -f="TESV_Papyrus_Flags.flg" ^
  -i="<import 1>;<import 2>;..." ^
  -o="<where you want the .pex>"
```

**The game paths differ between installs**, which is why they are written as
placeholders rather than committed as a script. The Creation Kit puts the
vanilla sources in one of the two game folders above depending on how it was
installed - check which one exists. The list is order-independent and the
separator is `;`.

If the mod depends on another framework's scripts, that framework's
`Scripts\Source` joins the `-i=` list, and a row joins the table above.

## Exclusion keyword - `RotM_NoPersonality`

Any actor that carries the keyword `RotM_NoPersonality` receives no traits at all: `RotM_Derive.DeriveForActor` returns an empty array. The keyword is a public contract, so any mod may distribute it to its own followers to opt them out.

- **FormID:** `0x000800` in `RulersOfTheMind.esl`. If the plugin or the form is not found, the derivation behaves as if the keyword were absent.
- **Effect:** derivation returns empty - no poles, no housecarl override. See `Scripts/Source/RotM_Derive.psc`, `HasNoPersonality` and `DeriveForActor`.

## The SKSE plugin

The project has no C++ yet. This section will say how to configure and
build the plugin - toolchain, presets, and where the DLL lands - once it does.

## Building inside a Mod Organizer 2 instance

If this repository sits inside a Mod Organizer 2 mod folder and `-o=` points at
the mod's `Scripts` folder, the game loads a build immediately. That
arrangement is convenient and entirely optional: it is one way of pointing
`-o=`, and nothing in the source depends on it.
