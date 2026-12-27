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
- In een emulator: **DAI Emulator 1.31 of nieuwer**. Het spel gebruikt de 8253-timer op de adressen
  `FC00`, `FC02`, `FC04` en `FC06` (zoals de echte DAI); oudere emulators gebruikten `FC00`-`FC03` en
  spelen dan verkeerd geluid.

## Besturing

| Toets | Actie |
|---|---|
| `Z` of pijl links | schip draait links rond de ring |
| `X` of pijl rechts | schip draait rechts rond de ring |
| spatie | starten / schieten |
| `P` (titelscherm) | paddle/joystick-besturing aan of uit |

**Paddle / joystick** (paddlepoort 1, X-as): naar links of rechts draaien beweegt het schip rond de ring,
in het midden blijft het staan. Knop A of B schiet en start het spel. De tekst onderaan het titelscherm
toont welke besturing actief is. In de emulator kies je in het menu *Paddles* een gamepad.

## Talen / languages

Het spel bestaat in het **Nederlands** (`-NL`) en in het **Engels** (`-EN`); de bestanden voor
beide talen staan bij de Releases. *The game comes in Dutch (`-NL`) and English (`-EN`) versions;
both are in the Releases. Controls: Z/X rotate, space fires and starts, P toggles paddle control
(paddle port 1, X axis rotates, button A or B fires).*

## Starten

**Van schijf (HFE / disk):** zet de bootbare schijf in drive 0, druk op een toets
op het DAI-opstartscherm, druk daarna op spatie.

**Van cassette:** typ `LOAD`, start de band en druk op spatie, typ daarna `RUN`.
Werkt met en zonder disksysteem.

**Handmatig:** `game.bin` is een ruw binair bestand voor adres `1000h`
(startpunt `1000h`). Na het laden: `CALLM 4096`. Het spel neemt de machine
over en keert niet terug naar BASIC.

Schijf- en cassetteafbeeldingen (`.hfe`, `.dai`, `.wav`) staan bij de
[Releases](../../releases), niet in de repository. De bestanden heten `DAI-Gyruss-NL.*` en `DAI-Gyruss-EN.*`.

## Bouwen

Vereist Python 3. De bron staat in `src/`; `game-NL.asm` en `game-EN.asm` zijn de volledige gegenereerde assemblerbronnen.

```
GAME_LANG=NL python3 mk.py    # of GAME_LANG=EN: maakt game.asm, game.bin en game.sym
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
