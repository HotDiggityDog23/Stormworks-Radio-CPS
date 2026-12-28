# Wiring guide

The two example vehicles are already wired. Use them to see how it goes together.

## Radio

| Radio chip | Connects to |
|---|---|
| Monitor | Screen: Video Signal |
| Touch | Screen: Touch Output |
| Antenna Data Out | Antenna: Data Send |
| Antenna Data In | Antenna: Data Recv |
| Transmit | Antenna: Transmit Mode |
| Frequency | Antenna: Frequency |
| Signal | Antenna: Signal Strength |
| PTT | A push button, wired to the microphone too |
| Ignition | Ignition switch or a toggle button |
| Volume | Speaker volume, if your speaker has it |

- Microphone audio goes to the antenna's **Audio Send**. The antenna's **Audio Recv** goes to the speaker.
- The screen, antenna, microphone, speaker and tones all need power. The screen also needs its **Power Switch** on.
- Use an antenna that has **Signal Strength**. The small one doesn't, and the radio needs it to change sites.
- Holding the microphone jack on the screen also works as push to talk.

### Tones

**DMR Radio Tones** has seven copies of the same part. Each one is set to a different tone with the part's sound picker.

| Picker | Tone | Radio chip node |
|---|---|---|
| warning1 | Startup | Startup Tone |
| warning2 | Talk permit | Talk Permit Tone |
| warning3 | Menu 1 | Menu Tone 1 |
| beep1 | Menu 2 | Menu Tone 2 |
| beep2 | Scan on | Scan On Tone |
| seatbelt | Scan off | Scan Off Tone |
| airhorn | Busy | Busy Tone |

**Emergency Tone**, **Alert Tone** and **Page Relay** are on/off outputs for whatever buzzer or light you like.

## Site

A site uses six antennas, plus one more if it links to other sites.

| Antenna | Data | Frequency | Transmit Mode |
|---|---|---|---|
| Control RX | Data Recv to **Control RX** | Control RX Freq | leave off |
| Voice 1 RX | Data Recv to **Voice 1 RX** | Voice 1 RX Freq | leave off |
| Voice 2 RX | Data Recv to **Voice 2 RX** | Voice 2 RX Freq | leave off |
| Control TX | **TX Data** to Data Send | Control TX Freq | Control Transmit |
| Voice 1 TX | **TX Data** to Data Send | Voice 1 TX Freq | Voice 1 Transmit |
| Voice 2 TX | **TX Data** to Data Send | Voice 2 TX Freq | Voice 2 Transmit |
| Link RX | Data Recv to **Link RX** | Link RX Freq | leave off |

- Voice 1 RX **Audio Recv** goes to Voice 1 TX **Audio Send**. Do the same for Voice 2. Without this, radios connect but nobody hears anything.
- Turn on **Site On**.
- The example site uses small antennas to stay compact. Swap in bigger ones for real coverage.
- To link two sites, add each one to the other's **Linked sites** in the CPS, and give each a Link RX antenna.

## Console

Wire the antenna, screen, microphone and speaker like a radio.

- **Console On** turns it on, or set it to always on in the CPS.
- **PTT** is for a microphone or foot switch. The TALK button on screen also works.
- **Second Antenna Freq** is optional: a receive-only antenna with its own speaker that plays the other talkgroup while MON is on.
- For dispatch priority, the console asks the site first, so sites have to be written with CPS 8 or later.

## Screen size

The screens have a hidden block about 5 m away from them, which is how they get enough pixels. If the game won't let you place one near the edge of the build area, move it toward the middle.
