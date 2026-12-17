# Silo translations (vendored)

Siku's interface translations are drawn from the translation catalogs that ship in two
AGPL-3.0 projects, used under that license:

- `android/`: `android-shared/src/androidMain/res/values*/strings_catalog.xml` from
  Silo-Server/silo-android at 765358ac2 (catalog 2026.12.17-5d93137, which adds `setup.error.jellyfinCompat`; 090915d1b added "Original language",
  `newProfile.requestsAllowed` and `notifications.type.watchlistAvailable`; the catalog languages came with 63c898084): English, Spanish,
  German, French, Brazilian Portuguese, Dutch, Italian, Polish, Turkish, Swedish, Danish,
  Norwegian Bokmål, Finnish, Czech, Croatian, Russian, Ukrainian, Hungarian, Romanian, Slovak,
  Slovenian, Bulgarian, Catalan, Lithuanian, Latvian, Estonian, Vietnamese, European Portuguese,
  Indonesian (Android's legacy folder `values-in`) and Malay. Silo's Japanese, Korean, Chinese,
  Arabic, Greek, Hebrew, Hindi and Thai catalogs are not vendored: Siku's fonts do not draw those
  scripts.
- `roku/`: `locale/*/strings.json` from Silo-Server/silo-roku at 6d469df
  (the catalog release it pins), its seventeen languages (English to Ukrainian above);
  silo-roku does not ship the languages after Ukrainian, so those come from the Android catalog alone.

Copyright their authors. Siku matches its own English interface text against these catalogs
(`tools/i18n_build.py`); text Siku has that Silo's apps do not is translated in
`i18n/siku/<language>.json`. To refresh, copy the files again from newer commits and run
`python3 tools/i18n_build.py`.
