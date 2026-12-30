**Automatic Clay Former 2.4.2** for Vintage Story 1.22. Place clay, pick a recipe, hold clay of the same type, and the form shapes itself.

**Fixed in the Vintage Doctor pages:**
- A line on the page "Automatic Clay Former isn't shaping my clay" had a cross symbol in its text that the game's font may not have, so it could show as an empty box (or as [x]). It now says "Sort out the problems above and it starts by itself."
- That line, and the closing note on the server's page, were drawn inside the card above them in the doctor's window, as if they were part of it. They now stand on their own below the cards.
- The card about the clay tool on servers without the mod no longer says the same thing twice.

**Install:** put the zip in your `Mods` folder. In multiplayer the server should have it too, so automatic forming takes clay like forming by hand.

---

**2.4.1:**

**For Vintage Story 1.22.8.** Nothing in the mod has changed since 2.4.0: this version is there so the Mod DB can list it for 1.22.8. It still works on 1.22.0 and later. The zip now has the mod's Mod DB page number in it, so Vintage Auto Update can find the page.

---

**2.4.0:**

**What's new: checks in Vintage Doctor.** With [Vintage Doctor](https://mods.vintagestory.at/show/mod/80941) installed too, Automatic Clay Former adds its own checks to the doctor's window (Ctrl+Shift+D or `/doctor`). Neither mod needs the other.
- **"Automatic Clay Former isn't shaping my clay"** (`/doctor clayformer`): goes through every reason the clay form you look at isn't being worked (your setting, the server, the clay in your hand, the recipe, the clay type, the distance, land claims, a pause, the tool on a server without the mod) and says what to do.
- **On the server:** whether automatic forming takes clay like forming by hand, whether it's turned off (with a button to allow it again), which players have which version, and whether every clay forming recipe in the game, other mods' included, can be finished automatically.
- **In your game:** whether automatic forming works where you are and why not, settings worth a second look, and what went wrong this session, with buttons to switch it on or to stop it on servers without the mod.
- **On an item's page:** whether Automatic Clay Former can make it, in about how many clicks and how much clay.
- The doctor also explains the mod's log messages (a settings file it couldn't read, with a button to start it afresh) and warns when an older clay former is installed alongside.

**Fixed:** the zip was still called `automaticclayformer_2.0.0.zip` in every release since 2.0.0. It's now named after its version.

**Install:** put the zip in your `Mods` folder. In multiplayer the server should have it too, so automatic forming takes clay like forming by hand.

---

**2.3.0:**

**What's new:**
- **Server admins can turn automatic forming off for everyone:** `/clayformer server off` (and `/clayformer server on` to allow it again). Every player's game then stops forming automatically on that server, whatever their own settings, and tells them in chat, also when they join. It's saved in the server's `ModConfig/AutomaticClayFormerServer.json`. Needs the `controlserver` privilege.
- Players need 2.3.0 in their game for it to apply; older versions don't know the switch.

**Install:** put the zip in your `Mods` folder. In multiplayer the server should have it too, so automatic forming takes clay like forming by hand.

---

**2.2.0:**

**What's new:**
- **Optional: work on servers that don't have the mod.** Turn on `WorkOnUnmoddedServers` in `ModConfig/AutomaticClayFormer.json`, or `/clayformer unmodded` in single player. It's **off by default**: on a server without the mod nothing takes clay for automatic forming, so it's free there, and the server may count that as cheating. The first time it works on such a server you get a warning in chat.
- On those servers the mod can't change your clay tool, so it uses the one you selected. With the single-voxel tool it can finish any shape; with another tool it does what it can and then asks you to switch.

**Install:** put the zip in your `Mods` folder. In multiplayer the server should have it too, so automatic forming takes clay like forming by hand. The `/clayformer` commands need 2.1.0 or newer on both the server and your game; `/clayformer unmodded` needs 2.2.0 in your game.

---

**2.1.0:**

**What's new:**
- **Commands start with `/` now:** `/clayformer` instead of `.clayformer`. The subcommands are the same: `on`/`off`, `range <blocks>` and `speed <clicks per second>`.
- **`/clayformer messages`** on its own switches the chat messages on or off; `/clayformer messages on` and `off` still work.
- **`/clayformer help`** says how to use the mod and lists the commands.
- The mod's home is now [Comp-any/Automatic-Clay-Former-](https://github.com/Comp-any/Automatic-Clay-Former-) on GitHub.
- Each player's settings are still their own, kept in their game's `ModConfig/AutomaticClayFormer.json`: the server passes the command on to your game. That needs 2.1.0 on both the server and your game.

**Install:** put the zip in your `Mods` folder. In multiplayer the server needs it too, because the server is what takes clay from your inventory. On a server without it, automatic forming stays off rather than forming for free.

---

**2.0.0:** Place clay, pick a recipe, hold clay of the same type, and the form shapes itself.

Based on [Automatic Clay Former](https://mods.vintagestory.at/show/mod/26337) by rekimchuk13 and its [1.22 update](https://github.com/prescko/Automatic-Clay-Former-V1.22) by prescko.

**Install:** put the zip in your `Mods` folder. In multiplayer the server needs it too, because the server is what takes clay from your inventory. On a server without it, automatic forming stays off rather than forming for free.

**What's new:**
- **Clay is used properly.** When the form's voxel pool runs out, one clay is taken from your hand for 25 more voxels, the same as forming by hand. Before, only the clay used to place the form was ever taken.
- **No more crash when leaving a world.**
- **Much less flickering of "ghost" voxels.** Every click now moves the form towards the recipe, and the Duplicate Layer tool is used the way the game actually applies it.
- **Respects your reach.** Game 1.22.4 and later reject clay forming beyond your reach; the mod no longer keeps retrying there.
- **One form at a time**, with clay of the form's own type.
- **Settings:** `.clayformer` (from 2.1.0: `/clayformer`) shows them; `on`/`off`, `range <blocks>`, `speed <clicks per second>` (default 20) and `messages on`/`off` change them. They're saved in `ModConfig/AutomaticClayFormer.json`.
- A mod icon for the in-game mod list.
