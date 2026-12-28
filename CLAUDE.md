# CLAUDE.md

**WalletPlus**: falsk Wallet-app (visningsnavn "Wallet"). Et boardingkort til tilskuerens by, dato og sæde ligger der allerede. Dansk UI. Se README.md.

Basis og fælles regler: https://github.com/Thyxo/Thyxo (guides/magi.md og guides/iphone-apps.md).

## Byg og udgiv

- `cd ios && xcodegen generate`. Test: `swiftc ios/WalletPlus/Model/*.swift ios/Tests/main.swift -o /tmp/t && /tmp/t`.
- `.github/workflows/ios.yml` (`claude/**` prøvebygges, kun `main` udgiver): IPA → Release → `sidestore/apps.json`. **Hent `main` før du pusher.** Hæv `MARKETING_VERSION` ved større ændringer.
- Ingen skærmbilleder eller UI-tests på GitHub: ejeren tjekker udseendet på telefonen. Hold builds hurtige.

## Arkitektur

- `Model/` er ren Swift: `Day` (datoer, danske tekster), `Cities`, `TicketInput` (`Draft`, fri tekst, `HomeSwipes`), `Pass` (`Tickets.trick`, 24 lokkekort, `CardCrop` finder kortet på et screenshot), `HomeGeo` (fra RePhoto), `Settings` (JSON oven på standarden).
- `App/AppModel.swift`: `draft` = valgt, `shown` = det der ses. `commit()` flytter det ene til det andet.
- `Views/`: `WalletScreen` (forside + menu), `SearchView`, `Sheets`, `ExpiredSheet` (også info-arket), `PassView` (kortet, mål i `P`), `CardFace`, `DiscoverSheet`, `QuickSheet` (hemmeligt ark + opsætning), `FakeHomeView`/`HomeSetupView` (fra RePhoto).
- `Model/PassDesign.swift`: billettens udseende med fletteord (`fill`), rækker/pladser (`Slot`, `Row`) og skabeloner. Gemmes i `Settings.designs`; nye felter skal have standard og med i `init(from:)`.
- `Views/TicketEditor.swift`: editoren (som SecretKeys' låseskærm-editor). Rammerne kommer fra `SlotKey`-ankre i `PassFace`, så de altid følger felterne. Alle ændringer går gennem `edit` (fortryd). `TicketGallery`: samling og skabeloner. Billeder: `PassImages` (Application Support/Billetter).
- `SecretPad` (TicketInput.swift) = de usynlige taster; `WalletScreen.padTop` er fladens top, også i `PadPractice`. Trykkene fanges med `simultaneousGesture`, så forsiden stadig kan rulle.
- Relæ (rum `keys`): læser `wallet {q | city, date, seat, at}` (`reset: true` nulstiller), `google {q, at}`, `lock {digits, done, at}`. Skriver `walletStatus {city, date, at}`.

## Hemmelig styring

- Hold 0,6 sek. på titlen "Wallet" = billet-arket (Klar, Nulstil, hjemmeskærm, opsætning). Søgefeltet tæller, når det lukkes.
- Usynlige taster under kortet: DDMM. `padShow` bestemmer, om billetten kommer straks eller når skærmen har vendt nedad.

## Nemme at ødelægge

- **Intet må skifte, mens det ses.** Kald kun `commit()`, når forsiden er dækket eller appen er i baggrunden.
- Lister, menuer, ark, kontakter og glasknapper er iOS' egne. Lav dem ikke om til egne tegninger.
- Målene i `PassView` er pt på 361 × 501, målt på ejerens skærmoptagelse (393 pt bred).
- **Ingen ægte data i repoet** (det er offentligt): ingen rigtige kort, navne, billetter eller firmalogoer. Ejerens eget kort hentes på telefonen.
- Appen må aldrig spørge efter kortoplysninger ("Debet- eller kreditkort" indlæser bare), og QR-koden er kun tekst, aldrig et rigtigt boardingkort-format.
- Forsiden med en aktiv billet er ikke med i ejerens video. Placeringen er et skøn, til der er et screenshot.
- App-ikonet er ejerens (28-12-2026), skåret til fuld firkant uden runde hjørner og kant, for dem laver iOS selv. Ændr det ikke uden at blive bedt om det.
- Falsk hjemmeskærm: hold filformatet ens med de andre apps (`fakehome-setup`).
