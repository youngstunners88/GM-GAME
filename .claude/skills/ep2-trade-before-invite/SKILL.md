---
name: ep2-trade-before-invite
description: A shopkeeper who can always be bought from again, and a companion who waits for the sale before calling the player away. Rich's counter after his lesson and after the story has moved on, Utah and the Gatling. TRIGGER on "purchase from Rich even after finishing", "forgot to buy something", "Utah should wait", "talks over the shop", or any NPC who invites Lil Blunt somewhere right after a shop or lesson.
---

# Trade before the invitation

- **Lesson -> TRADE -> invitation.** `Ep2ArmoryIntro.Stage.TRADE` sits between the Sharps lesson and Utah's "Follow me out front". Utah speaks when the counter has closed (2.5 s
  after Rich's last word), when Lil Blunt walks away from it, or after 40 s of standing there without asking.
- The chamber tells the intro two things every frame: `trading` (counter open or Rich still speaking) and `at_counter`. At the post Utah's own clock stands still while
  either is true, so going back for something never starts the demonstration without him.
- **Rich sells for good** once visited: `_rich_sells()` lists the beats. The offer on screen is `_tick_rich_counter()`; without it the counter worked but nobody was told.
  It also calls Rich back behind his counter from wherever he was working, and lets him go when Lil Blunt leaves.
- A new beat after the Armory visit must be added to `_rich_sells()`, or the counter silently shuts in it.
- The counter during the lesson does not pause the tree (`_open_shop`): anything that runs on its own clock must check `_shop_open`.

Gate: `tests/ep2_bar_fixes_test.tscn` ("Rich and Utah").
