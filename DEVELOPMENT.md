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
| Romantasy `Source\Scripts` | `Romantasy.psc`, the declaration file of its Papyrus functions (MIT, shipped with Romantasy); `RotM_Exit` reads a follower's Romantasy level. Romantasy is optional at runtime; the file is only needed to compile |
| Adventurers of Tamriel 1.6.0 `Scripts\Source` | `AoT_Api.psc` and the scripts it names (the public source of Adventurers of Tamriel, tag or release 1.6.0); `RotM_AoT` calls its contracts API (version 1.1) so a follower can take a guild contract while the player sleeps. Adventurers of Tamriel is optional at runtime: nothing calls `RotM_AoT` unless `AdventurersOfTamriel.esp` is installed |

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

## The public contract

`Scripts/Source/RotM_API.psc` is the API other mods compile against (see the README). Changing it follows two rules:

- **An existing function never changes** its name, parameters, return type or meaning. A new capability is a new function, and `GetApiVersion()` goes up by one in the same change.
- **A published token never changes.** The tokens live in `RotM_Derive.GetPoleTokens` and `GetTopicTokens`, index by index with `GetPoleIds` and `GetTopicIds`; the README table lists the same pairs in the same order.

- **Tokens are compared with `==`, never by byte.** The log of a test run wrote `Cautious` and `False` for tokens the source spells `cautious` and `false`: Papyrus does not keep the case of a string, so a handler (ours or someone else's) sees whichever spelling the VM happens to hold. `==` between strings ignores case. Code that parses the log must compare without case too.

The functions in `RotM_API` only delegate to internal scripts. A mod that wants to listen to `RotM_TalkTrigger` needs a form of its own (a quest is enough), because a ModEvent is delivered to a form, not to a global function.

## Options and the SkyUI menu

- `RotM_Config` is the only reader and writer of the player's options: one `StorageUtil` int per option under `RotM_cfg:<name>` (object `None`), and the default of each is the literal the code used before the menu. The getters that matter (`RotM_Talk.GetCooldownBaseDays`, `RotM_Approval.GetFavorDelta`/`GetCrimeDelta`, `RotM_Exit.GetExitThreshold`, `RotM_Needs.IsEnabled`/`IsEnabledCached`) read the key on every call, so no cache has to be refreshed. A new option is a new key with its default in `RotM_Config`, a state in `RotM_MCM`, and a reader at the one place it changes.
- `RotM_MCM` extends `SKI_ConfigBase` and lives on the quest `RotM_MCMQuest` (`0x00080F` in `RulersOfTheMind.esl`, Start Game Enabled, one script, no alias). Because it is Start Game Enabled, the quest's FormID is also an entry in the mod's `.seq` file; adding a Start Game Enabled quest without that line is the classic way a menu never shows up.
- The "SkyrimNet Bridge" page is listed only while `RulersOfTheMind_SkyrimNet.esl` is loaded (`RotM_MCM.BuildPages`, run each time the menu opens). Its switch belongs to the main mod (`RotM_Bridge`, StorageUtil `RotM_Bridge:on`), and the bridge reads it through `RotM_API.IsBridgeEnabled` and hears changes through the ModEvent `RotM_BridgeSwitch`, so the main scripts never name a bridge type.
- The needs option also arms or disarms the meal ability and the sleep hook when it changes (`RotM_Needs.ApplyNeedsOption`), so it works without a load.

## The optional SkyrimNet bridge

`bridge-skyrimnet\Scripts\Source` builds the same way, with two more imports: the folder itself and SkyrimNet's script sources. Its `RotMSN_MCM` names `SKI_ConfigManager`, so the SkyUI import must be SkyUI's full script sources, not only `SKI_ConfigBase`. That script exists only to take the bridge's old menu off the SkyUI list in saves that had it.

## The SKSE plugin

The project has no C++ yet. This section will say how to configure and
build the plugin - toolchain, presets, and where the DLL lands - once it does.

## Building inside a Mod Organizer 2 instance

If this repository sits inside a Mod Organizer 2 mod folder and `-o=` points at
the mod's `Scripts` folder, the game loads a build immediately. That
arrangement is convenient and entirely optional: it is one way of pointing
`-o=`, and nothing in the source depends on it.
