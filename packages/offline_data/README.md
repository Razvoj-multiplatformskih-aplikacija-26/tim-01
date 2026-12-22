# Lokalni podaci mobilne aplikacije

`OfflineReviewStore` je čist Dart port u paketu `domain`. Ovaj adapter koristi drift, ali ne uvozi Flutter, `dart:io` ili native SQLite. Android aplikacija predaje `QueryExecutor` i zatvara `OfflineDatabase` nakon `repository.dispose()`.

Pregled i detalj recenzija čitaju isključivo `watchReviews()` / `watchReview()`, odnosno SQLite. `loadReviews()` takođe čita samo SQLite. Uspešan HTTP odgovor najpre se upisuje u bazu; drift tok zatim obaveštava UI. Neuspešno osvežavanje zadržava podatke i poslednje uspešno vreme osvežavanja.

Sve tabele imaju vlasnički `scope`. Keš, nacrti, omiljeni uređaji, red i obaveštenja jednog naloga ne učitavaju se za drugi nalog. `clearPrivateCache()` zaustavlja sinhronizaciju, briše keš, nacrte i odbijene operacije i zadržava samo neposlate operacije pod prvobitnim vlasnikom. Kasni HTTP odgovor posle odjave ne vraća obrisani keš. Nova instanca za originalni nalog obnavlja optimistički prikaz iz reda.

Nove recenzije, izmene sopstvenih recenzija na proveri i izbor omiljenih uređaja upisuju se lokalno. Nacrt može sadržati nedovršen i nevalidan tekst. Za slanje recenzije važe zajednička domenska pravila. Po entitetu je dozvoljena jedna neposlata operacija; novi upis čeka da se prethodni potvrdi ili odbije. Prijavljivanje recenzije zahteva server; moderacija nije dozvoljena ovom mobilnom adapteru.

Red koristi trajni SQLite `sequence` za FIFO. UUID ključa i nepromenljivo telo zahteva nastaju u istoj transakciji kao optimistički prikaz. Broj pokušaja i sledeće dozvoljeno vreme upisuju se pre HTTP poziva. Uspeh uklanja operaciju tek nakon prijema odgovora; izgubljen odgovor zato dovodi do ponavljanja istog zahteva i ključa.

Automatska sinhronizacija kreće pri otvaranju i proverava red na 15 sekundi. Aplikacija je dodatno pokreće pri povratku u prvi plan. Odlaganja su 5, 10, 20, 40, 80, 160 i najviše 300 sekundi, uz ovaj period provere. Prvi zahtev koji još nije na redu zadržava kasnije operacije. Ručni pokušaj preskače odlaganje. Mrežna nedostupnost, HTTP 408/429 i 5xx zadržavaju red. Istek prijave zaustavlja pokušaje do nove prijave i nove instance repozitorijuma.

Poslovno odbijanje uklanja zahtev iz reda, vraća serverovu verziju i pravi trajno obaveštenje sa razlogom i originalnim tekstom. Obaveštenje preživljava navigaciju i restart, a briše se pri odjavi, isteku prijave ili korisnikovoj potvrdi. Odbijena namera ne šalje se automatski ponovo. Korisnik može da kopira tekst, pročita važeću verziju i unese novu izmenu. Serverova verzija i vreme merodavni su nakon potvrde; lokalno vreme služi prikazu i rasporedu ponavljanja, a ne odlučivanju o sukobu.

Generisani drift kod je uključen radi pokretanja iz čistog klona. Posle izmene šeme:

```powershell
Set-Location packages/offline_data
dart run build_runner build
dart format lib
dart run test
dart analyze
```

Testove pokretati iz ovog paketa preko `dart run test` kako bi SQLite native asset hook bio aktiviran. Testovi koriste stvarne SQLite datoteke i pokrivaju restart, izgubljen odgovor, trajni konflikt, izolaciju naloga, offline odjavu, nacrte, omiljene uređaje, istek sesije, FIFO pri istom vremenu i odjavu tokom slanja.
