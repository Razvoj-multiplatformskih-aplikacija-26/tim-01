# KT3 – plan i realizacija commitova

KT3 je nadogradnja postojeće KT1/KT2 verzije `f0b4fdf2c77b919e01d91d05fbd964fbdf3445a0` iz repozitorijuma `Razvoj-multiplatformskih-aplikacija-26/tim-01`.

Prvobitni plan imao je osam stavki, po četiri za svakog člana. Tokom predaje stavke 5, 6 i 7 spojene su u jedan commit. Stvarna realizacija zato ima **šest KT3 commitova**, uključujući završni dokumentacioni commit uz ovaj fajl.

## Ostvarena istorija

| Prvobitna stavka | Autor | Commit | Sadržaj |
|---|---|---|---|
| 1 | Milisasv | `fbdd4d0` — `feat(shared): define offline ports and versioned sync API` | Domenski portovi za lokalni store i PDF izvoz, verzija u API ugovoru, sync HTTP metode i testovi grešaka/sesije. |
| 2 | milos10824 | `6e92a87` — `feat(server): persist idempotent sync and resolve conflicts` | Migracija PostgreSQL-a, snapshot, trajni odgovori za ključ operacije, verzionisanje i pravila sukoba. |
| 3 | Milisasv | `2a69f20` — `feat(offline): add durable SQLite cache and outbox` | Drift šema i generisani fajl, tokovi, nacrti, omiljeni, FIFO red, retry, rollback, izolacija vlasnika i SQLite testovi. |
| 4 | Milisasv | `516717e` — `feat(plugin): export device guides through native Android PDF` | Kotlin PDF, sistemski dijalog, kanal, ishodi, fallback, testovi, registracija i Android build podešavanja. |
| 5–7 | milos10824 | `2267774` — `feat(kt3): integrate offline sessions, mobile flows and sync tests` | Obnova/odjava sesije i Bloc tokovi, mobilni host i ekrani, nacrti, omiljeni, status veze, inbox, PDF akcija, web fallback, UI i SQL testovi i skripte provere. |
| 8 | Milisasv | `docs(kt3): explain decisions verification and defense demo` — dokumentacioni commit uz ovaj fajl | Glavni README, `KT3.md`, `KT3_PROVERA.md`, serverski README i ovaj pregled. |

Ova tabela opisuje stvarne autore i spajanje stavki. Prvobitna raspodela osam odvojenih commitova zamenjena je navedenom istorijom. Pregled se može proveriti komandom:

```powershell
git log --reverse --format='%h %an %s' f0b4fdf2c77b919e01d91d05fbd964fbdf3445a0..HEAD
```

U stavci 3 workspace prvo registruje `offline_data`; stavka 4 dodaje plugin. Mobilne zavisnosti i upotreba oba paketa dolaze zajedno u `2267774`. Testovi pojedinih slojeva prate svoj kod, a objedinjeni commit uključuje proveru celog sistema.

## Arhivirani ZIP paket

ZIP pripremljen 20. 12. 2026. sadrži tadašnji kompletan izvor u `tim-01/`, numerisane patch-eve `komitovi/01.patch` do `08.patch`, njihov `plan.json`, zbirni `KT3_SVE_IZMENE.patch` i `PRVO_PROCITAJ.md`. Patch-evi su provereni redom nad početnim commitom i odgovaraju prvobitnoj podeli pre spajanja stavki 5–7.

Paket je arhiva pripremljenih izmena. Za aktuelan projekat koristiti klon objavljenog `main`; završna dokumentacija usklađena je posle izrade ZIP-a. Na već ažurirani `main` ne primenjivati iste patch-eve ponovo. Za pregled stare podele koristiti zasebnu kopiju početne verzije, uz pregled svakog patch-a pre primene. Ne resetovati zajedničku istoriju radi ponovnog pravljenja tih commitova.

ZIP izostavlja `.git`, build artefakte, lokalnu bazu, keš i privatne `.env` fajlove. Uključuje `.env.example`, root `pubspec.lock` i generisani drift `database.g.dart`. Zavisnosti i lokalni platformski fajlovi obnavljaju se Flutter alatima.

## Provera i odbrana

Pokretanje, potrebni alati i demo nalozi su u [README-u](README.md). Pravila i ručni tok odbrane su u [KT3.md](KT3.md), a bodovne stavke i rezultati u [KT3_PROVERA.md](KT3_PROVERA.md). Oba člana treba da razumeju ceo KT3, odluke i odbačene mogućnosti i da umeju da izvedu malu izmenu uživo.

Iz korena projekta:

```powershell
flutter pub get
.\tool\verify.ps1
.\tool\build_android.ps1 -NoPub
Push-Location apps/mobile
flutter build web --no-pub
Pop-Location
git status --short
```

Za punu SQL proveru podesiti zasebnu test bazu prema [serverskom README-u](apps/server/README.md); bez tih promenljivih SQL testovi su eksplicitno preskočeni. HTTP smoke se pokreće dok Compose server radi. Rezultati poslednje provere uz `2267774` zabeleženi su u `KT3_PROVERA.md`; build i native PDF demo imaju zasebno navedene datume provere.
