<p align="center"><img src="curseforge/images/FreeRank-logo-400.png" width="120" alt="FreeRank logo"></p>
<h1 align="center">FreeRank</h1>
<p align="center">Plans your climb to PvP rank 14: battlegrounds left, weekly cap, Call to Arms, match history, gear costs, capture and resurrection timers.</p>
<p align="center">version <b>0.5.0</b> · WoW Forever (1.60.1) · <code>/frk</code></p>

![FreeRank](curseforge/images/frank_1.png)

## Screenshots

<table>
<tr>
<td width="50%" valign="top"><img src="curseforge/images/frank_2.png" alt="The next rank first"><br><b>The next rank first</b><br><sub>Aim for any rank, at your pace, with or without your weekly quests.</sub></td>
<td width="50%" valign="top"><img src="curseforge/images/frank_3.png" alt="Timers in the battle"><br><b>Timers in the battle</b><br><sub>Know how long is left to take a point back, and when the next resurrection wave comes.</sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="curseforge/images/frank_4.png" alt="Alterac at a glance"><br><b>Alterac at a glance</b><br><sub>Every tower and graveyard, with the time left on each capture.</sub></td>
<td width="50%" valign="top"><img src="curseforge/images/frank_5.png" alt="Your PvP gear, priced"><br><b>Your PvP gear, priced</b><br><sub>The items of your class by slot, and what your list still costs.</sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="curseforge/images/frank_6.png" alt="Every match counts"><br><b>Every match counts</b><br><sub>Each battleground is written down with what it really gave.</sub></td>
<td width="50%" valign="top"><img src="curseforge/images/frank_7.png" alt="Out in the world"><br><b>Out in the world</b><br><sub>Kills and deaths outside battlegrounds, by zone and by player.</sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="curseforge/images/frank_8.png" alt="Side by side"><br><b>Side by side</b><br><sub>Your characters on one ladder, with the players of your guild and group who use FreeRank.</sub></td>
</tr>
</table>

FreeRank answers one question: **how many battlegrounds are left until rank 14**, or until any rank you aim for. It reads your rank, the weekly cap and the Call to Arms in the game, learns from the battlegrounds you play, and draws the way there.

## Plan

- Battlegrounds left to any rank: at your share of wins, all won and all lost. Drag the slider to try another share.
- The **weekly cap** and the **Call to Arms** of each week are part of the plan.
- Set your battlegrounds a day, or drag the end of the line to a date: the other one follows.
- **Weekly quests** are shown with their points. Click one to count it in the plan.

## In the battleground

- Captures with the time left, and the last moment to take a point back: Arathi Basin, Alterac Valley, Darkspear Islands.
- Score, with who wins and when, from the bases held and the captures that are running. In Darkspear Islands, also what a flag gives with your number of bases.
- The next **resurrection wave** of your graveyard, and a Release button when you die.
- Flag return, and **quick calls**: buttons that speak in the battleground chat. You can change their text.
- **Shift-click a timer** to say it in the battleground chat: end of the match, capture, flag, resurrection. Out of combat only, the game blocks it during a fight.

## Matches

- Each battleground is written down with the rank points, Honor, marks and reputation it really gave.
- Points an hour by battleground, your best hours, reputation of each battleground with the ones left to the next standing and to Exalted, export.

## Gear

- The PvP items of your class by slot, with one set per specialization.
- Click what you want: the Honor and marks still missing, and about how many battlegrounds they take.
- Hover an item to compare it with what you wear.

## World and ladder

- Kills and deaths out of battlegrounds: by zone, by class and by player. Each fight keeps the level, race and class of the other player and how many you were on each side, as far as they were seen.
- An alert when you meet a player who killed you. Another one for any enemy player who comes near, off by default.
- Your characters on one ladder, with the players of your guild and group who use FreeRank. **Your rank points are shared with them by default**: turn it off in the options, World and sharing.
- Pin the players you want to keep on the ladder, remove the others, or clear the list in one click. Every change can be undone.

Your battleground queues show under the compact bar while you wait, with an alert when one is paused and who is offline or busy in your group. When you can enter, a countdown under the game's invitation window says how long is left.

A compact bar, a summary after each battleground and alerts for a new rank, the weekly cap and Honor almost full complete it. Each part can be turned off.

## Commands

- `/frk` opens the window, `/frk options` the settings
- `/frk test` shows the battleground window with sample data, Arathi Basin then Darkspear Islands, to place it
- `/frk queue` shows a sample queue: paused, resumed, then ready to enter
- `/frk diag` prints what the game answers, to join to a bug report

## Free Hub

FreeRank works on its own. With **Free Hub** installed, its options and profiles open inside the hub next to the other Free addons.

## Good to know

- Built for WoW Forever. This is the first public version: reports are welcome in the comments.
- Until enough of your matches are measured, the plan uses the usual points of a win and a loss.
- A capture that was already running when you came in shows `<2:55`: it ends then or sooner.
- The resurrection wave of a graveyard is known after your first death there, then estimated.
- Flag timers and the Warsong Gulch score are read in the game's English messages.
- The tenth weekly quest is not published yet: it shows `?`.
- Nothing is done for you: releasing and calling start with your click.
- Your data stays on your computer, except your rank points, class and side: they are sent to your guild and group while sharing is on (the default), never in a battleground.

## For developers

- `python3 -I tests/run_tests.py` plays the whole addon in a stand-in for the game (needs `pip install lupa`)
- `curseforge/shots/README.md` says how to draw the pictures again
- Points, caps and Call to Arms are read from the game first; `Data.lua` holds the fallbacks. Item numbers are in `GearData.lua`.
