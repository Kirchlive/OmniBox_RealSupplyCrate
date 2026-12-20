# OmniBox RealSupplyCrate

**What did your last 60 Reals buy you?**

Each Damaged Undermine Supply Crate costs five Tarnished Undermine Reals. Open a crate, loot it as usual, then type `/orsc` to see what dropped, how often you’ve found each item and how much you’re getting per Real.

![Statistics for 12 example crates showing hits, quantities and estimated Auction House values](images/01-statistics.png)

*English UI rendered from the add-on’s Lua code. The five views use sample drops, fictional characters and illustrative prices.*

## How often did it drop?

In the example above, **three of twelve crates contained Dark Runes**. Those crates held seven runes in total. That gives you a **25% hit rate** and **0.58 runes per crate**. Two stacks of the same item in one crate count as one hit. Every unit still counts toward the total.

Click an item to see the smallest and largest haul, the average per hit and a 95% Wilson interval. The interval shows how much uncertainty remains after a short run.

![Dark Rune details showing three hits, seven units and a 95% Wilson interval](images/05-item-details.png)

With **Auctionator** installed, the footer estimates the total value, value per crate and value per Real using your local price cache. The priced-unit count tells you how much of your loot the estimate covers. Prices can change, and actual sales may differ.

## Find a specific opening

Use **History** to check which character opened a crate, when they opened it and what was inside. Click any row for the full list of items and quantities. In the example below, Rowan found two Dark Runes, four Dreamfoil and two Large Brilliant Shards in crate #12.

![History showing the loot from two characters, including two Dark Runes in crate number 12](images/02-history.png)

## See what you are still missing

**Loot pool** shows a reference list alongside your own results, including items you have yet to find. Candidate and removed items have separate labels. If you loot an unlisted item, the add-on records it automatically.

![Loot pool comparing observed items, candidates and materials removed from the pool](images/03-loot-pool.png)

Your counters start at zero. Search by item name or ID, sort by hits or quantity, and switch between crate IDs **272151** and **293714** to compare them separately.

## Compare results with other players

Choose **Account**, **Character** or **Session** for your own results. To build a larger sample, open **Sharing** and choose who can contribute.

- **AccountLink** combines totals from your approved connections when both sides opt in.
- **Guild sync** exchanges totals with participating guild members who are online.
- **Export and import** let you exchange an OR1 code with a player outside your guild. The **Community** view combines all enabled sources and manual imports.

![Sharing controls with AccountLink and guild sync disabled, plus manual export and import options](images/04-sharing.png)

**Sharing is off by default.** Each export contains your own totals for both crate IDs and a persistent source ID. A newer compatible snapshot updates the same source, so importing it twice won’t double the count. Your character names and individual opening history stay out of the payload. Guild members can still see the sender, and recipients can keep a copy.

## Get started

1. Enable the add-on in **WoW Forever**. It works on its own and supports English and German.
2. Open one crate from your bags and loot it completely. The add-on checks that the crate was consumed before counting the opening.
3. Type `/orsc` or `/realcrate`. Choose **Statistics** to review your results or **History** to inspect the latest opening.

**Useful commands**

- `/orsc pool` opens the loot reference. `/orsc share` opens the sharing controls.
- `/orsc link on` enables the optional OmniBox AccountLink integration. Use `/orsc link off` to disable it.
- `/orsc guild on` enables guild exchange. Use `/orsc sync` to request updates or `/orsc guild off` to stop sharing.
- `/orsc export` and `/orsc import` exchange OR1 codes. The **CSV** button exports statistics for the selected scope and crate filter.
- `/orsc test` checks the local data. `/orsc bridge` opens a diagnostic report for troubleshooting.

*WoW Forever 1.60.1 · Beta · By Kirchlive*
