# Iron Regent voice lines

Voice direction: low-register, deliberate, authoritative, metallic resonance. The shipped prototype uses generic synthesized voices; it is not a clone of any actor. The six Round 1 clips were produced with the locally installed eSpeak synthesizer and light processing. The five Round 2 additions were rendered locally with Windows SAPI `Microsoft David Desktop` (rate +1) and saved as 22050 Hz mono 16-bit PCM WAVs. All lines are original text written for this project and do not imitate a named actor or reuse a commercial recording.

| Trigger | Audio key | Line |
|---|---|---|
| Round 1 opening | `opening` | “Valdoria stands. I will not yield.” |
| Round 1 first patrol | `patrol` | “The gates are broken. Let them come.” |
| Ruin Colossus encounter | `boss` | “A stone giant. Then stone will break.” |
| Special / ultimate | `special` | “By arcane fire!” |
| Round 1 victory | `victory` | “The city endures. The iron oath holds.” |
| Defeat | `defeat` | “This is not the end.” |
| Round 2 opening | `foundry_opening` | “The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces.” |
| Round 2 first patrol | `foundry_patrol` | “Slag-troopers. The Foundry turns its workers into weapons.” |
| Forge Sentinel encounter | `forge_boss` | “A Forge Sentinel. Then its furnace heart will break.” |
| The Crimson Sovereign encounter | `sovereign` | “A crimson crown over a black coat. I will tear it down.” |
| Round 2 victory | `foundry_victory` | “The Foundry is silent. The Rune-Key is ours. The Forbidden Archive awaits.” |

Each shipped voice clip is paired with an on-screen subtitle cue (see `audio_manager.gd`).
