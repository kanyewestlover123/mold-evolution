---
tags: [roblox, siege-engine]
---
# Plots

File: `src/ServerScriptService/Plots.lua`. Gives each player who joins the first free plot (Plot1 to Plot8), and frees it when they leave. Part of [[Siege Engine]], built in [[M2 The launch]].

- Sets the plot's `OwnerUserId` and the player's `PlotId` attribute.
- The gate sign over the pen changes from "Empty Plot" to "Name's Plot".
- Other scripts call `Plots.Get(player)` to find a player's plot (M3 pen, M4 crank station and Ball Shop).
- The slingshot and Sell stall are shared, so they aren't part of a plot.
