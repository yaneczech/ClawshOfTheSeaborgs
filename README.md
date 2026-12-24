# Clawsh of the Seaborgs

Taktická hexová řež kyborgických korýšů na dně moře. Urvi soupeři klepeto, nacvakni si ho a pusť se s ním do něj. Sesterská hra Bug Bangu.

**Stav:** hratelná hra s kompletním sortimentem: pět korýšů, dvanáct modulů, čtyři dna, pět herních režimů a kampaň. Hraje se u jednoho počítače nebo po síti: proti kamarádům, proti počítači, nebo obojí najednou.

## Spuštění
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/admin/Documents/GitHub/ClawshOfTheSeaborgs
```
Nebo otevři projekt v Godotu 4.8 a dej F5. První start chvíli trvá, připravuje se grafika.

## Jak se hraje
- Proti sobě stojí dvě frakce: oranžoví **Vrakaři** a modří **Hlubináři**. Svůj znak nosí nastříkaný na krunýři i na klepetu. Liší se jen vzhledem, ne pravidly.
- Každý má tři korýše a dvě nabíječky. V tahu dojde každý korýš až 3 pole a pak jednou zaútočí.
- **Rána za 2 a víc bere klepeto, náraz bere záda.** Urvaný modul ránu ztlumí, ubere jen 1 život, a dopadne na zem.
- Na modul na zemi stačí šlápnout. Kdo má plno, klikne na svého korýše a vymění ho.
- Z beden padají i bílé zásoby, které pomůžou hned po šlápnutí: **KPZ** vrátí až 2 životy, **energeťák** přidá 2 kroky a **lepidlo** korýše zapře.
- **Třesk:** za každý ztracený život a urvaný modul má tým dílek vzteku, za pád do propasti dva. Se sedmi (v souboji a Posledním krabovi se čtyřmi) smí jeden korýš předvést svou největší ránu. Je od volné hry dál, ve všech režimech i v kampani.
- Vyhrává, kdo vyřadí tři korýše, nebo zničí obě nabíječky. Po 12 kolech rozhodnou zbylé životy.
- **První hra** učí chodit, praštit, urvat a nacvaknout. **Druhá hra** přidá bedny a zapření: kdo neútočil, toho nikdo neposune a rána ho bolí o 1 méně. **Volná hra** otevře všechno: každý si sestaví posádku, dá jí moduly a společně vyberete dno. „Zamíchat“ vylosuje všechno znovu.

### Další režimy
- **Souboj:** jeden na jednoho, dva různé útoky za tah, tři náhradní moduly v kapse.
- **Poslední krab:** dva až čtyři hráči, každý za sebe. Od 3. kola vře voda od kraje a hřiště se zmenšuje.
- **Šrotovné:** bod za urvaný modul, dva za vyřazení, hraje se do sedmi.
- **Král hromady:** kdo má na konci kola uprostřed hřiště víc korýšů, bere bod. Hraje se do čtyř.

Na každé místo jde posadit člověka nebo lehký, střední či těžký počítač.

### Hra po síti
Jeden hráč hru založí (**Hra po síti → Založit**) a pošle ostatním svou adresu, až tři se k ní připojí. V domácí síti se hra většinou najde sama. Kdo je každý jinde, zapne si se všemi stejnou VPN (Hamachi, ZeroTier, Tailscale, Radmin). Žádný server není potřeba. Všichni musí mít stejnou verzi hry a hostitel musí hru pustit přes firewall (TCP 24816, hledání v okolí UDP 24817).

Když kamarád uprostřed zápasu odejde, dohraje za něj počítač. Když odejde hostitel, zápas končí.

### Kampaň Reklamace
Lodi chyběl v krabici jeden šroubek. Parta ho jde reklamovat do podmořského úřadu o devíti podlažích. Čeká na ni jedenáct misí na rozvětvené cestě (jeden průchod jich má devět), výhody na výběr a dva konce. **Moduly, které na konci mise máš, ti zůstanou.** Postup se ukládá sám.

Než klikneš, hra ukáže zranění, směr odhození i to, který modul odletí a kam. Krok jde vrátit, dokud nezaútočíš.

## Dál
- [KONCEPT.md](KONCEPT.md): čím se hra liší a kam má růst
- [game/README.md](game/README.md): pravidla do detailu, kód a testy
