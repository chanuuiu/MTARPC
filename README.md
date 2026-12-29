# Discord Rich Presence for MTA:SA

<p align="center">
  <img src="https://raw.githubusercontent.com/chanuuiu/MTARPC/refs/heads/main/images/preview.webp" alt="Discord Rich Presence preview" width="650">
</p>

<p align="center">
  <a href="https://github.com/chanuuiu/MTARPC/releases/latest">
    <img src="https://img.shields.io/badge/Download-Latest%20Release-2ea44f?style=for-the-badge&logo=github&logoColor=white" alt="Download">
  </a>
  <a href="https://github.com/chanuuiu/MTARPC">
    <img src="https://img.shields.io/badge/GitHub-MTARPC-181717?style=for-the-badge&logo=github&logoColor=white" alt="GitHub">
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/MTA:SA-1.6.0%2B-blue?style=flat-square" alt="MTA:SA 1.6.0+">
  <img src="https://img.shields.io/badge/Language-Lua-2C2D72?style=flat-square&logo=lua&logoColor=white" alt="Lua">
  <img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="MIT License">
</p>

A lightweight Discord Rich Presence resource for **Multi Theft Auto: San Andreas** that shows the player's active character, vehicle or current activity on their Discord profile.

## Features

- Shows the active character name
- Shows current activity (driving, riding, swimming, zone, etc.)
- Optional Discord server button
- Fully configurable `CONFIG` table
- No external dependencies

## Installation

1. Download or clone this resource into `mods/deathmatch/resources/[gamemode]/discordrpc`.
2. Create an application in the [Discord Developer Portal](https://discord.com/developers/applications) and copy its **Application ID**.
3. Open `rpc.lua` and set `CONFIG.APPLICATION_ID` (and any other options you need).
4. Start the resource (`start discordrpc`) or restart your server.

## Configuration

| Option | Default | Description |
| --- | --- | --- |
| `APPLICATION_ID` | `""` | Discord Application ID (required) |
| `SERVER_NAME` | `"My MTA Server"` | Server name shown in the presence |
| `BUTTON_LABEL` | `"Join Discord Server"` | Optional presence button label |
| `BUTTON_URL` | `""` | Optional presence button URL (button hidden when empty) |
| `DEVELOPMENT_BUILD` | `false` | Adds "Development Build" to the status |
| `ACCOUNTS_RESOURCE` | `nil` | Resource that must be running before reading character data |
| `CHARACTER_NAME_DATA` | `"characterName"` | Element data key for the full character name |
| `CHARACTER_PLAYER_NAME_DATA` | `"characterPlayerName"` | Fallback element data key |
| `UPDATE_INTERVAL` | `15000` | Refresh interval in milliseconds |
| `DEBUG_OUTPUT` | `true` | Enable or disable debug output |

Set the character name from your gamemode with element data:

```lua
setElementData(localPlayer, "characterName", "John Doe")
```

## Requirements

- [Multi Theft Auto: San Andreas](https://multitheftauto.com/) 1.6.0+
- Discord desktop app running on the player's PC

## License

[MIT](LICENSE)
