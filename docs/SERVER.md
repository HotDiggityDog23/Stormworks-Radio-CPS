# Running your own system server

The server hands out one person's channels and sites, and keeps everyone's radios in one contact list. It needs a Linux machine with Docker Compose.

## Install

    git clone https://github.com/HotDiggityDog23/Stormworks-Radio-CPS
    sudo bash Stormworks-Radio-CPS/server/install.sh

It prints an **owner code**. Everything goes in `/opt/dmr-list`. Run it again to update. Your channels, contacts and code stay.

It listens on port 8095 without encryption, so don't forward that port. Put it behind a web server that does HTTPS, such as Caddy:

    dmr.example.com {
        reverse_proxy 127.0.0.1:8095
    }

## Point the program at it

Change `defaultList` near the top of `cps/main.go` to your address and `RW` in `cps/web/app.js` to your system's name, then build the program.

## Set it up

1. Join the system in DMR CPS, click **Owner sign-in** and enter the owner code.
2. Click **Publish from a radio** to set the channels, sites, messages and page groups.
3. Publish again whenever you change them. Members' radios update to match.

**Remove items** takes a contact, channel or site off the system.

## What members can do

- Read the channels, sites and contacts. No code is needed, so anyone with the address can.
- Add and remove their own radios in the contacts. Nobody can take an ID that belongs to someone else.
- Nothing else. The server ignores channels sent by members.

One person can have 25 radios on the system, and one connection can add 20 new ones an hour.

The locks in DMR CPS keep people from changing the system's channels by accident. They can't stop someone from editing a chip on their own computer.
