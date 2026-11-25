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

## The public contract - `RotM_API` (API version 1)

Other mods talk to Rulers of the Mind through one script, `Scripts/Source/RotM_API.psc`. **That script is the contract**: its functions keep their names, parameters and meaning for as long as `RotM_API.GetApiVersion()` stays at or above the version that introduced them. Every other `RotM_*` script is internal and may change between versions without notice, so call `RotM_API` and nothing else. All functions are `global`; compile against `RotM_API.psc` and call them as `RotM_API.<Function>(...)`.

| Function | Returns |
|---|---|
| `GetApiVersion()` | `int` - the contract version, `1` today |
| `HasNoPersonality(Actor)` | `bool` - the actor carries the exclusion keyword |
| `GetTraits(Actor)` | `string[]` - the actor's 2 or 3 trait tokens; empty for `None` or an excluded actor |
| `GetTraitLabel(string)` | `string` - display name of a trait token (`greedy` -> `Greedy`); `""` if unknown |
| `GetApproval(Actor)` | `int` - approval toward the player, -100 to 100; `0` for an actor never met |
| `WillActOnOwn(Actor)` | `bool` - the actor will act on its own (loot, trade, study...) at its present approval and needs |
| `GetLikes(Actor)` | `string[]` - the topic token the actor likes, as an array of one; empty if none |
| `GetDislikes(Actor)` | `string[]` - the topic token the actor dislikes, as an array of one; empty if none |
| `IsPhobic(Actor)` | `bool` - the actor's phobia is on (disliked topic in the fight, and the trait `cowardly`) |
| `GetStableId(Actor)` | `string` - `<plugin>:<local form id>` of the actor's base; survives load order changes |
| `SetVoiceDelegate(string, bool)` | `bool` - take (`true`) or give back (`false`) the voice, see below |
| `IsVoiceDelegated()` | `bool` - a loaded plugin holds the voice |

**Approval is read-only.** The contract has no way to change a follower's approval, on purpose.

### Tokens

Traits and topics are named by stable English tokens, never by the internal ids. The internal id is what the saved state and the log lines use; a token never changes once published.

| Token | Internal id | Kind |
|---|---|---|
| `greedy` | `Ganancioso` | trait |
| `detached` | `Desapegado` | trait |
| `honorable` | `Honrado` | trait |
| `opportunist` | `Oportunista` | trait |
| `cautious` | `Cauteloso` | trait |
| `reckless` | `Temerario` | trait |
| `proud` | `Orgulhoso` | trait |
| `humble` | `Humilde` | trait |
| `loyal` | `Leal` | trait |
| `fickle` | `Voluvel` | trait |
| `studious` | `Estudioso` | trait |
| `practical` | `Pratico` | trait |
| `sociable` | `Sociavel` | trait |
| `aloof` | `Arisco` | trait |
| `gluttonous` | `Glutao` | trait |
| `frugal` | `Frugal` | trait |
| `demanding` | `Exigente` | trait |
| `flexible` | `Flexivel` | trait |
| `brave` | `Corajoso` | trait |
| `cowardly` | `Covarde` | trait |
| `magic` | `magia` | topic |
| `undead` | `mortosvivos` | topic |
| `daedra` | `daedra` | topic |
| `dragons` | `dragoes` | topic |
| `thalmor` | `thalmor` | topic |
| `nobility` | `nobreza` | topic |
| `drink` | `bebida` | topic |
| `animals` | `animais` | topic |

Trait tokens come in axis pairs, in this order: `greedy`/`detached`, `honorable`/`opportunist`, `cautious`/`reckless`, `proud`/`humble`, `loyal`/`fickle`, `studious`/`practical`, `sociable`/`aloof`, `gluttonous`/`frugal`, `demanding`/`flexible`, `brave`/`cowardly`.

**Compare tokens with `==`, never by byte.** A token (a trait, a topic, or the parts of a pool string) can reach your handler in any letter case: the same trait may arrive as `cautious` in one call and `Cautious` in the next, because Papyrus does not keep the case of a string. `==` between two strings ignores case, so `asTrait == "cautious"` is the right test. Do not compare the bytes, do not hash the string, and do not use it as a case-sensitive key; lower-case it first if you must store it.

### The event - `RotM_TalkTrigger`

Every line the mod delivers sends the ModEvent `RotM_TalkTrigger` with four values, in this order:

| # | Type | Value |
|---|---|---|
| 1 | `Form` | the follower that speaks |
| 2 | `string` | the trigger: `loot`, `loot_big`, `sell`, `sell_big`, `buy`, `buy_inn`, `buy_big`, `buy_cheap`, `refuse_trade`, `leave`, `leave_crime`, `leave_hurt`, `study_done`, `taste_hit`, `city_enter`, `city_enter_night`, `city_enter_city`, `city_enter_town`, `dragon_seen`, `combat_start`, `combat_start_hurt`, `combat_start_strong`, `rest_start` |
| 3 | `string` | the trait that spoke: a trait token, or `taste:<topic>:<+\|->` on `taste_hit` |
| 4 | `string` | the pool of the line: `p:<trait>`, `c:<trait>+<trait>` (two traits in conflict), or `t:<topic>:<+\|->` |

Register on a form of your own, and register again after every game load (ModEvent registrations do not survive a load). The handler must declare exactly these four parameters, in this order:

```
RegisterForModEvent("RotM_TalkTrigger", "OnRotMTalkTrigger")

Event OnRotMTalkTrigger(Form akFollower, string asTrigger, string asTrait, string asPool)
EndEvent
```

### Voice delegation

A mod that brings its own voice (generated speech, its own dialogue) can take the voice: `RotM_API.SetVoiceDelegate("MyMod.esp", true)`, with your plugin's file name. From then on the mod still decides who speaks, when, and with which trait, and still sends `RotM_TalkTrigger`, but it no longer plays its own pre-written line: your handler speaks instead. `SetVoiceDelegate("MyMod.esp", false)` gives the voice back.

- The delegation counts only while the plugin named as owner is loaded. Uninstalling the delegate gives the voice back on its own, so the followers are never left mute.
- While another loaded plugin holds the voice, a second owner is refused (the call returns `false` and nothing changes).
- The delegation is kept in the save.

The player's own "Play the voiced line" option (below) is a separate switch. It composes with the delegation and never takes the voice: with the option off the mod plays nothing and your handler still receives the event.

## Options (SkyUI MCM)

With SkyUI installed the mod adds a menu, *Rulers of the Mind*. Every option keeps the value the mod had before the menu existed, so a save that never opens it behaves as before. An option takes effect in the same save at once and stays in the save; nothing needs a new game.

| Page | Option | What it does |
|---|---|---|
| General | Followers talk on their own | Off: followers stop commenting by themselves (the panel and the dialogue menu still work) |
| General | Play the voiced line | Off: the mod plays no line, so there is no voice and no subtitle; the event is still sent |
| General | Pause between lines | 25% to 400% of the default pause between lines (default 100%) |
| General | Detailed log | Off: the shop, study and panel lines leave `Papyrus.0.log` |
| Autonomy | Go shopping, Craft at a station, Study spell tomes | Off: followers do not start that activity on their own; one already under way finishes |
| Autonomy | Hunger, thirst and sleep | Needs a survival mod; off: followers stop tracking needs |
| Approval | Size of favor and crime changes | 25% to 300% of what a favor adds and a crime takes away, from the next one on |
| Approval | A follower leaves at or below | -100 to -10 (default -80); counts from the next drop in approval |
| Information | - | Read only: the mod and API version, the dependencies found in this game, and who holds the voice, if anyone |
| Debug | Write the options to the log, Restore every option | One log line with every option; every option back to its default |

The options live in `RotM_Config`, one `StorageUtil` key each (`RotM_cfg:<name>`, no object). They are internal: another mod that wants to read the mod's state uses `RotM_API`.

## Building

See [DEVELOPMENT.md](DEVELOPMENT.md).

## Contributing

Issues and patches are welcome. Because the development history lives
elsewhere, a pull request is judged on the code alone - explain the why in the
description rather than assuming shared context.
