# FreeRank — CurseForge

## Fields

- **Project name:** FreeRank
- **Summary:** Plans your climb to PvP rank 14: battlegrounds left, weekly cap, Call to Arms, match history, gear costs, capture and resurrection timers.
- **Main category:** PvP
- **Extra categories:** Battleground (if the site offers it)
- **Logo:** `images/FreeRank-logo-1024.png` (the 400 px version is there if needed)

## Gallery (title — description)

1. `images/frank_1.png` — **FreeRank** — How many battlegrounds to rank 14, and when you get there.
2. `images/frank_2.png` — **The next rank first** — Aim for any rank, at your pace, with or without your weekly quests.
3. `images/frank_3.png` — **Timers in the battle** — Know how long is left to take a point back, and when the next resurrection wave comes.
4. `images/frank_4.png` — **Alterac at a glance** — Every tower and graveyard, with the time left on each capture.
5. `images/frank_5.png` — **Your PvP gear, priced** — The items of your class by slot, and what your list still costs.
6. `images/frank_6.png` — **Every match counts** — Each battleground is written down with what it really gave.
7. `images/frank_7.png` — **Out in the world** — Kills and deaths outside battlegrounds, by zone and by player.
8. `images/frank_8.png` — **Side by side** — Your characters on one ladder, with the players of your guild and group who use FreeRank.

The pictures are drawn outside the game by running the addon's own code, with the game's icons and made-up players: see `curseforge/shots/README.md`.

---

## Description (paste into the Markdown editor)

# FreeRank

How many battlegrounds until rank 14? FreeRank does the maths, with the weekly cap, the Call to Arms and your own win rate.

![143 battlegrounds left, arriving on 7 January](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/plan.webp)

Pick another rank, change how many you play a day, or drag the end of the line to a date.

## During the battle

![The window during a real match in Darkspear Islands](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/live.webp)

Who is going to win and when, how long until each base is captured, when the flag comes back, and the next resurrection wave. For a base you are losing, it also tells you how long you have to take it back.

The buttons on top send a quick call to your team: incoming, help, flag up.

## Shift-click to tell your team

Every timer in the window can be said in the battleground chat. Hover it to read the message first, then Shift-click.

![Shift-clicking the Gold Mine timer sends it to the battleground chat](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/say.gif)

It works on:

- the score: `Horde wins in about 8:49, around 2,000 to 1,580, if nothing changes`
- a base: `Gold Mine: ours in 0:51, hold it`
- the flag and the next resurrection

You don't have to type while someone is running at you, and nobody has to ask "how long?". You can't flood the chat either: the same timer waits 10 seconds before it can be sent again. The game doesn't allow it while you are in combat.

## Alterac Valley

![Towers and graveyards in Alterac Valley](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/alterac.webp)

Every tower and graveyard with its own timer.

## Afterwards

What each battleground really gave you, which one pays best per hour, and at what time of day.

![Match history](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/matches.webp)

## Gear

Click the pieces you want to see how much Honor and how many marks are missing.

![PvP gear by slot](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/gear.webp)

## Out in the world

It counts your kills and deaths in the open world too, and warns you when you meet somebody who killed you before.

![Kills and deaths in the open world](https://raw.githubusercontent.com/DecardCainSuite/FreeRank/main/curseforge/page/world.webp)

**About sharing:** your rank points, class and faction are sent to guild and group members who also use FreeRank, so you can compare. This is on by default. You can turn it off in Options, World and sharing.

`/frk` opens the window. `/frk test` shows the battleground window with sample data, `/frk queue` a sample queue.

## What's new

**0.5.0**

- Your battleground queues under the small rank bar: time in queue, average wait, ready to enter
- An alert when a queue is paused, and who is offline or busy in your group. The game doesn't give the reason itself
- A countdown under the invitation window: how long you have left to enter

**0.4.0**

- Ladder: pin the players you want to keep, remove the others, or clear the list in one click. Every change can be undone
- The Ladder scrolls, and no longer stops at 9 players

**0.3.0**

- Shift-click a timer to say it in the battleground chat

**0.2.1**

- Your honorable kills, lifetime and today, on the game's PvP page

**0.2.0**

- Time left in Arathi Basin and Darkspear Islands, from the bases each side holds
- Your record against each class in the open world
- Points, Honor and reputation per hour, waiting at the gates included

---

Found a bug, or something missing? Tell me in the comments or on [GitHub](https://github.com/DecardCainSuite/FreeRank/issues).

Most windows on this page are drawn from the addon's own code, with sample data.


## Support my work

I make these addons on my own and they are free. If they are useful to you and you want to help, thank you!

[![Ko-fi](https://raw.githubusercontent.com/DecardCainSuite/FreeHub/main/curseforge/page/kofi.png)](https://ko-fi.com/decardcain)[![PayPal](https://raw.githubusercontent.com/DecardCainSuite/FreeHub/main/curseforge/page/paypal.png)](https://paypal.me/flocautank)
