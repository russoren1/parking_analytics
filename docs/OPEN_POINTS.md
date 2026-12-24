# Open points

State: 24 December 2026, provisional window up to 23 December 2026.

## Final data

- The end date is still open (probably 27 December 2026). `docs/FINAL_UPDATE.md` describes the final update.
- The weather of a day is complete only after the collector run at about 08:10 on the next day. A dump for 27 December must therefore be made on 28 December after 08:15.

## Events that could not be fully documented

The research covers 27 October 2026 to 10 January 2027. Events without a documented visitor number stay in `events_manual.csv` with an empty `attendance` and `size_class = unknown`. They do not count in the models.

- **Concerts and shows (Hallenstadion, St. Jakobshalle, Festhalle Bern, KKL, Olma halls):** no published visitor numbers. For most past shows we found no report after the event, so the status is still `planned`. Venue pages delete past events, so the lists may be incomplete.
- **Christmas markets:** only Basel published a total for 2026 (over one million). For Bern and Winterthur we found no report after the opening, so these markets are still `planned` and `seasonal_event` stays 0 there. The sensitivity check with `seasonal_event` is therefore incomplete.
- **Ice hockey:** no published number yet for SC Bern on 19 and 23 December and for four home games of the ZSC Lions.
- **FC Basel - FC Zurich, 19 December:** abandoned after about 15 minutes, no visitor number found.
- **Not searched systematically:** women's leagues, handball in Zurich, Basel and Bern, basketball, volleyball, smaller halls (Halle 622, Volkshaus, Kongresshaus, Musical Theater Basel, Kursaal Bern, Congress Center Basel) and congresses. Fairs at Messe Basel in November and December may be missing.
- **Kloten and Dübendorf** (EHC Kloten, The Hall) are separate towns and were left out.

Postponed or moved, therefore not listed: swiss interior expo Bern (9-11 November), Baloise Session of 27 October (moved to 15 October).

## Figures to treat with care

- Zibelemärit: 80,000 is the usual expected scale ("up to"), not a count.
- Basel Autumn Fair: "around one million" visitors, divided by the 16 days of the main fair.
- AGRAMA Bern and Basel Christmas market: "over" 50,000 and "over" one million visitors, so the values per day are lower bounds.
- Running events (Basler Stadtlauf, Zürcher Silvesterlauf) count participants only, not spectators.
- Berufsmesse Zurich: "a good 25,000" pupils in five days, exactly at the limit of 5,000 per day.
- FC Basel numbers and some kick-off times come from Wikipedia season pages and were partly cross-checked with media reports.

## Conduct of the research

- Some pages were opened before their robots.txt had been checked (two bluewin articles, one weltfussball page, some srf.ch, guidle.com and rsi.ch pages). bluewin and weltfussball exclude AI crawlers. Later these sites were only used through search results. One transfermarkt page was deleted unused.
