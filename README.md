# WalletPlus

En iPhone-app, der ligner **Wallet** (iOS 26). Tilskueren nævner en by og en dato, og boardingkortet ligger der allerede.

## Effekten

Du åbner Wallet for at vise en billet. Under betalingskortet ligger et boardingkort til byen, de drømmer om, på deres dato og i deres sæde. Det er "købt" for 55 dage siden. De kan scanne koden med deres egen telefon: dér står det samme.

Med en dato, der er **overstået** (fx en fødselsdag), ligger billetten i stedet under **⋯ → Udløbet**, mellem 24 almindelige gamle billetter.

## Sådan vælger du billetten

| Metode | Sådan |
|---|---|
| **Usynlige taster** | Den sorte flade under kortet er en talblok. 14. juli = tryk `1 4 0 7` |
| **Falsk hjemmeskærm** | Dine swipes er datoen (3 sideskift) eller en by fra din liste (2). Tryk på Wallet, og appen åbner ud af ikonet |
| **Søgefeltet** | Skriv `rom 14/7 12a` i "Søg i Wallet", og luk med krydset |
| **Relæet** | Tilskueren søger på byen i Fake Google eller skriver den med SecretKeys (rum `keys`) |
| **Billet-arket** | Hold 0,6 sek. på titlen "Wallet" |

Metoderne lægges sammen: byen fra relæet og datoen fra hjemmeskærmen giver én billet.

### Usynlige taster

Fladen under kortet er delt som telefonens tastatur: 1-9, 0 i midten nederst, og nederst til venstre sletter. Let prik pr. ciffer, tydelig vibration, når datoen er færdig, to hårde ved en forkert dato. I opsætningen kan tasterne vælge dato (4 tryk), by fra listen (2) eller begge (6: byens nummer først), og der er en øveskærm. Tasterne virker kun, når der ikke ligger en billet: nulstil først.

### Swipes på hjemmeskærmen

Det er feltet, hvor swipet **starter**, der tæller. Brug de 4 nederste rækker, kolonne 2-4:

```
 ·   1   2   3
 ·   4   5   6
 ·   7   8   9
 ·  10  11  12
```

- **Dato:** 1) måneden, 2) dagens tier (rækken: øverste = 0, så 1, 2, 3), 3) dagens ener (10 = 0).
  14. juli: start på 7, så et sted i række 2, så på 4.
- **By nr. 7:** start på 10 (= 0), så på 7.
- **Kolonne 1 er neutral:** swipe derfra, når du bare vil bladre.
- 3 tryk på et tomt sted = billet-arket.

## Billet-editoren

Hold på "Wallet" → **Ret billetten**. Tryk på det, du vil rette: logo, felter, symbol, billede eller kode. Tryk på baggrunden for farver og på det orange plus for et nyt felt. Fletteord som `{by}`, `{dato}` og `{sæde}` følger tilskuerens valg. **Billetter** har dine egne og skabeloner: fly, fly med stribekode, tog og koncert.

## Før første show

1. Hold på "Wallet" → Opsætning.
2. **Hent mit kort fra et screenshot** af din ægte Wallet. Det klippes ud og bliver på telefonen.
3. Skriv dit navn, og ret selskaber og betalinger, så de ligner dine egne.
4. Sæt den falske hjemmeskærm op (3 screenshots, eller filen fra RePhoto/Stopwatch+).

**Nulstil** mellem to tilskuere: hold på "Wallet" → Nulstil.

## Godt at vide

- En ny billet dukker aldrig op, mens forsiden ses. Den lægges på plads bag et ark, bag søgningen, fra hjemmeskærmen, eller når appen har været lukket.
- Alle navne, kort og billetter i repoet er opdigtede. QR-koden er kun tekst og kan ikke bruges til at rejse. Appen kan ikke betale.

## Installation

SideStore/LiveContainer → Sources → `https://raw.githubusercontent.com/Thyxo/WalletPlus/main/sidestore/apps.json`
