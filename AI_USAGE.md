# AI usage

| Date | Tool | Task | What worked | What needed correction |
|---|---|---|---|---|
| 2026-11-28 | Claude | Review the methods and prepare the Parking Analytics briefing | The review identified the status and source-age issues, the limited number of rainy Saturdays and the need to group model evaluation by date. | The initial slide query used successful log entries as a proxy for usable measurements. The measurement start was revised from 19 to 26 October. The coverage and usability measures now have distinct definitions. |
| 2026-11-28 | Codex | Implement and verify the review in the analysis notebooks | Notebooks 02–09 ran in Jupyter with the pinned project packages against a local restore of the 28 November export using a read-only role. The Basel parser also passed fixture checks, and the Bern codes were compared with the feed and the historical export. | The shared SQL returned 292,204 usable measurements out of 332,145 (88.0%) and 97 balanced-panel garages, compared with the briefing estimates of 88.3% and 89. The review uses the executed figures. The Bern City West extra feed ID is located at the published City West site, whose separate location could not be verified. |

The raw exports and database credentials are outside the repository.
