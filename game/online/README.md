# Hra přes internet (Epic Online Services)

Hráč založí místnost, dostane kód o devíti číslicích a pošle ho ostatním. Nikdo se neregistruje a nepotřebuje VPN. Epic jen najde hostitele podle kódu a pomůže počítačům spojit se přes routery. Zápas běží přímo mezi počítači hráčů, a když to nejde, přes přenosový server Epicu. Funguje to napříč všemi distribucemi se stejnou verzí hry: Mac, Windows, Linux, Microsoft Store i Steam. Hra v domácí síti a přes VPN zůstává beze změny a Epic nepoužívá.

Dokud chybí klíče, hra internet nenabízí a sestaví se bez knihovny Epicu.

## Co je potřeba udělat jednou u Epicu

1. Přihlas se na <https://dev.epicgames.com/portal> a založ organizaci.
2. Vytvoř produkt **Clawsh of the Seaborgs**.
3. V nastavení produktu (**Product Settings → Clients**) přidej **Client Policy**:
   - typ **Peer2Peer**, tedy pro nedůvěryhodný klient, kterým hra u hráčů je,
   - s povinným přihlášeným uživatelem (*User required*).
4. Tamtéž přidej **Client** s touhle politikou.
5. Pokud portál u organizace (**Organization → Agreements**) žádá o souhlas s podmínkami pro Game Services, projdi je a potvrď.
6. Ze stránky produktu opiš pět hodnot: Product ID, Sandbox ID, Deployment ID, Client ID a Client Secret. Sandbox a deployment použij ty pro ostrý provoz (*Live*). Různé deploymenty se navzájem nevidí.

Klíče typu *TrustedServer* do hry nepatří. Client Secret politiky Peer2Peer se s hrou nutně dostane k hráčům, proto nesmí mít víc práv, než je potřeba.

Přihlášení ke hře je anonymní (*Device ID*). Žádné Epic Account Services ani obchod Epic Games není potřeba.

## Kam klíče patří

Zkopíruj `eos_credentials.example.cfg` z téhle složky do kořene projektu jako `eos_credentials.cfg` a doplň hodnoty. Soubor je v `.gitignore` a do veřejného repozitáře nepatří. Potom:

```sh
bash game/source/get_eos.sh
```

Skript stáhne doplněk [epic-online-services-godot](https://github.com/3ddelano/epic-online-services-godot) 3.1.0 (EOS SDK 1.20.1.2), ověří kontrolní součty a uloží ho do `addons/eos`. Pokud máš zrovna otevřený editor Godotu, pak ho restartuj.

## Ověření

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -- --online-self-test
```

Zkouška se přihlásí, otevře místnost a najde ji. Stačí jeden počítač. Když Epic něco odmítne, vypíše číslo výsledku. Stejný přepínač umí i hotová hra.

Skutečný zápas je pak potřeba zkusit na dvou počítačích, nejlépe v různých sítích (třeba jeden přes mobilní data). Dvě hry na jednom počítači se spojit nemůžou, pro Epic jsou jeden hráč.

Bez klíčů a bez internetu běží testy s náhradním Epicem:

```sh
Godot --headless --path . -s res://game/tests/online_test.gd
FAKE_EOS=/prázdná/složka bash game/tests/net_play.sh 4 2
FAKE_EOS=/jiná/prázdná/složka bash game/tests/net_back.sh
```

## Sestavení

`build_release.sh`, `build_store.sh` i `build_steam.sh` si doplněk stáhnou samy, pokud najdou `eos_credentials.cfg`. Klíče můžou ležet i jinde: `EOS_KEYS=/cesta/klice.cfg`. Skripty zkontrolují, že knihovna je ve všech balících, a na Macu podepíšou i ji.

## Co je dobré vědět

- Kód je pozvánka, ne heslo. Kdo ho má, může dovnitř, dokud nezačne zápas. Pak se vrátí jen ten, kdo už uvnitř byl.
- Při přímém spojení počítače hráčů navzájem vidí svou IP adresu, stejně jako přes VPN.
- Epic vidí anonymní číslo počítače, IP adresu a otisk kódu místnosti. Jméno mu hra neposílá. Před vydáním to patří do zásad ochrany soukromí a do dotazníku Microsoft Store.
- Spojení potřebuje přibližně správný čas v počítači.
- Knihovna Epicu přichází s podmínkami Epicu, doplněk má licenci MIT.
