# Clawsh of the Seaborgs

Taktická hexová řež kyborgických korýšů na dně moře. Urvi soupeři klepeto, nacvakni si ho a pusť se s ním do něj. Sesterská hra Bug Bangu.

**Stav:** hratelná hra s kompletním sortimentem: pět korýšů, osm modulů a čtyři dna. Hraje se zápas pro dva u jednoho počítače, od menu až po výsledek a odvetu.

## Spuštění
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/admin/Documents/GitHub/ClawshOfTheSeaborgs
```
Nebo otevři projekt v Godotu 4.8 a dej F5. První start chvíli trvá, připravuje se grafika.

## Jak se hraje
- Každý má tři korýše a dvě nabíječky. V tahu dojde každý korýš až 3 pole a pak jednou zaútočí.
- **Rána za 2 a víc bere klepeto, náraz bere záda.** Urvaný modul ránu ztlumí, ubere jen 1 život, a dopadne na zem.
- Na modul na zemi stačí šlápnout. Kdo má plno, klikne na svého korýše a vymění ho.
- Vyhrává, kdo vyřadí tři korýše, nebo zničí obě nabíječky. Po 12 kolech rozhodnou zbylé životy.
- **První hra** učí chodit, praštit, urvat a nacvaknout. **Druhá hra** přidá bedny a zapření: kdo neútočil, toho nikdo neposune a rána ho bolí o 1 méně. **Volná hra** otevře všechno: každý si sestaví posádku, dá jí moduly a společně vyberete dno. „Zamíchat“ vylosuje všechno znovu.

Než klikneš, hra ukáže zranění, směr odhození i to, který modul odletí a kam. Krok jde vrátit, dokud nezaútočíš.

## Dál
- [KONCEPT.md](KONCEPT.md): čím se hra liší a kam má růst
- [game/README.md](game/README.md): pravidla do detailu, kód a testy
