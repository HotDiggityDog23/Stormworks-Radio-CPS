# Stormworks DMR

A trunked digital radio system for Stormworks: Build and Rescue, with a Windows program to set it up.

![Mobile radio](docs/images/radio.png)

- **Mobile radio** with a working touchscreen: zones, scan, private calls, messages, call alerts, paging and emergency
- **Radio sites** that link together. Radios move to the strongest one on their own
- **Dispatch console** with talkgroup tiles, unit list, paging, emergency handling and a call log
- **Talkaround channels** that go straight from radio to radio with no site
- **DMR CPS**, the program that writes the radio, site and console chips
- **Roadworks Wireless Information System**: join with one click to get its channels and share contacts, or make your own system

## Download

Get `Stormworks-DMR.zip` from the **Releases** page. The program needs Windows with Edge or Chrome, and nothing else.

Windows may say it doesn't recognize the program, because it isn't code signed. Click **More info > Run anyway**, or build it yourself from `cps/`.

## Quick start

1. Copy everything inside the zip's `vehicles` folder to `%APPDATA%\Stormworks\data\vehicles`.
2. In Stormworks, spawn **DMR Example Site** and turn on its toggle button.
3. Spawn **DMR Example Radio** close to it and turn on its toggle button.
4. The radio shows **Main** in the top right corner when it finds the site.

Both use the CPS defaults, so any new radio you make in the CPS works with that site.

## Make your own

1. Open DMR CPS and click **New site**, then **New radio**.
2. Give each radio its own ID, then click **Write**. The chip goes to your Stormworks microcontrollers.
3. In the vehicle editor, open a microcontroller and load the chip you wrote.
4. Wire it up using the [wiring guide](docs/WIRING.md).

Writing a chip doesn't change one that's already on a vehicle. Load it again after every change.

![DMR CPS](docs/images/cps.png)

## Dispatch console

Click **New console** in the CPS, then use the chip with **DMR Console Screen**.

![Dispatch console](docs/images/console.png)

## Roadworks Wireless Information System

Click **Join the Roadworks Wireless Information System** on the Codeplugs page. There's no code to enter.

- New radios can start with the system's channels and sites. You only pick a name and an ID.
- When you write a radio that's on the system, its name and ID go in everyone's contacts, and theirs go in yours.
- Only the owner can change the system's channels.

Nothing is sent or downloaded until you join. Radio names and IDs on the system can be seen by anyone.

## Make your own system

Pick **My own system** when you make a new radio. You can create any channels and sites you like, and none of it is shared.

To give your group the same channels, set up one radio and click **Make system file**. Share `DMR System.json` in the same folder as the program, and their new radios start with it.

To run a server like the Roadworks one, see [running your own](docs/SERVER.md).

## What's in here

| Folder | What it is |
|---|---|
| `cps` | DMR CPS source: Go, HTML and JavaScript |
| `firmware` | Lua for the radio, site and console |
| `parts` | The screens and tones as loadable vehicles, plus an example site and radio |
| `server` | The Roadworks system's server |
| `docs` | Wiring and server guides |

## Build it

    python firmware/build.py        # Lua to cps/web/fw.json
    python parts/source/build.py    # part mods and their vehicles
    cd cps
    go build -trimpath -ldflags "-s -w -H windowsgui" -o "DMR CPS.exe" .
    node ../tests/chips.test.js     # optional check

## Notes

- Fan-made. Not affiliated with Geometa, Stormworks: Build and Rescue or Motorola Solutions. Product names belong to their owners.
- The screens and tones are component mods stored in each vehicle's own folder. Keep that folder with the vehicle when you share it.
