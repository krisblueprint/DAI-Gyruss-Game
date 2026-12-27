# DAI Gyruss

Een Gyruss-kloon voor de **DAI Personal Computer** (Intel 8080A, 2 MHz, 1978).
Geschreven in 8080-machinecode, met kleur, een regenboog-rasterbalk, sterrenveld
en geluid van de DAI. Voor de vloeiende banen gebruikt het spel de **AM9511**
rekenchip (uitbreiding).

*An original Gyruss clone for the Belgian DAI Personal Computer, written in
8080 assembly. Uses the AM9511 APU for floating-point movement.*

[![Titelscherm](startscreen.png)](startscreen.png)

## Vereisten

- Een DAI met **AM9511** (of een emulator waarbij de AM9511 aan staat). Zonder
  AM9511 toont het spel: `GEEN AM9511 GEVONDEN - ZET HEM AAN`.
- De DAI-ROM's (niet meegeleverd, zie [NOTICE](NOTICE)).

## Besturing

| Toets | Actie |
|---|---|
| `Z` of pijl links | schip draait links rond de ring |
| `X` of pijl rechts | schip draait rechts rond de ring |
| spatie | starten / schieten |

## Starten

**Van schijf (HFE / disk):** zet de bootbare schijf in drive 0, druk op een toets
op het DAI-opstartscherm, druk daarna op spatie.

**Van cassette:** typ `LOAD`, start de band en druk op spatie, typ daarna `RUN`.
Werkt met en zonder disksysteem.

**Handmatig:** `game.bin` is een ruw binair bestand voor adres `1000h`
(startpunt `1000h`). Na het laden: `CALLM 4096`. Het spel neemt de machine
over en keert niet terug naar BASIC.

Schijf- en cassetteafbeeldingen (`.hfe`, `.dai`, `.wav`) staan bij de
[Releases](../../releases), niet in de repository.

## Bouwen

Vereist Python 3. De bron staat in `src/`.

```
python3 mk.py          # maakt game.asm, game.bin en game.sym
python3 mkloader.py game.bin loader.prog   # BASIC-lader (cassette/schijf)
```

Hulpmiddelen: `asm80.py` (eigen 8080-assembler), `sprites.py` (spritegenerator),
`mkloader.py` (BASIC-lader).

## Geheugenkaart (kort)

| Adres | Inhoud |
|---|---|
| `0500h` | variabelen |
| `1000h` | code |
| `3000h`-`4FFFh` | sprites (voorverschoven) |
| `5000h`-`5110h` | tabellen |
| `5800h`-`5900h` | ring, sterren |
| `61B8h`-`BFFFh` | display list |

## Status

Getest met de eigen DAI-emulator. Op echte hardware is het nog niet geprobeerd;
geluid en speelgevoel zijn niet op echte hardware gecontroleerd.

## Licentie

[MIT](LICENSE). Zie [NOTICE](NOTICE) voor merknamen en wat niet is inbegrepen.
