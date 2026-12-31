# ROADMAP — Kindlify

Flutter nelineární čtečka starověkých textů z korpusu WorldLibraryProject (bundly, slovní oblak, souhrny), 1080 děl s dřevorytovými obálkami.

Rozdíl mezi plánem a skutečným stavem k **31. 12. 2026**, ověřeno proti hlavní větvi repa. Co z repa ověřit nejde, je označené „neověřeno“.

## Stav

- Stav: udržované
- Poslední commit 2026-12-16
- Sdílené balíčky: žádné; chybí Ol1n Pass, telemetrie, žádost o hodnocení

## Zbývá

- [ ] Backlog z `Prompts/00-PLAN-kindlify.md` Fáze 5: inline reader mode (surový text přes `byte_start/byte_end`), hledání napříč knihami, uživatelské anotace (Drift tabulka), iPad split-view, auth pro server — plán je jinak zastaralý (server/RAG streaming se neprosadil; neověřeno, zda je záměrně opuštěn).
- [ ] Fáze 3 plánu (živé RAG souhrny přes SSE) a Fáze 2 (stahování z DGX) v kódu nejsou (`lib/features/reader/data/` má jen `bundle_loader`, `reader_repository`) (neověřeno, zda ještě chtěné).
- [ ] Větší velikost obálek z archivovaného zdroje 832×1248 (`PLAN-covers.md`; neověřeno).

## Poznámky

- Žádný aktivní plán; vydáno 1.5.0 (obálky pro všech 1079 děl, mřížka knihovny).

## Údržba

Po milníku odškrtni hotové, doplň nové a oprav datum. Podrobnosti patří do plánů, tady je jen výtah.
