# KT3 – mapa zahteva, dokaza i odbrane

Provera je rađena prema originalnoj specifikaciji „KT3 – Rad bez mreže“, objavljenoj 3. 12. 2026, sa maksimumom od **20 bodova**. Brojevi u tabeli su maksimumi stavki, a ne obećana ocena. Nastavnici biraju demonstraciju i izmenu uživo; oba člana brane ceo sistem i mogu dobiti različite bodove.

Osnova rada je postojeći repozitorijum `Razvoj-multiplatformskih-aplikacija-26/tim-01`, commit `f0b4fdf2c77b919e01d91d05fbd964fbdf3445a0` (`feat(apps): connect mobile and backoffice to shared server`). KT3 je nadogradnja te radne kopije: postojeći klijenti, server, domenska pravila i paketi su povezani sa novom lokalnom bazom, redom i pluginom. Programski deo objavljen je na `main` zaključno sa `2267774`; ovaj dokument pripada završnom dokumentacionom commitu. Stvarna podela i spajanje prvobitnih stavki 5–7 opisani su u [pregledu commitova](PLAN_KOMITOVA_KT3.md).

## Obavezna osnova

| Zahtev | Dokaz u projektu |
|---|---|
| Jedan klijent radi offline na dozvoljenoj platformi | Android bira native host u [main.dart](apps/mobile/lib/main.dart), koji pravi `OfflineDatabase` u [offline_host.dart](apps/mobile/lib/data/offline_host.dart). |
| SQLite preko drift-a | [database.dart](packages/offline_data/lib/src/database.dart), uključen generisani `database.g.dart` i native executor u Android composition root-u. |
| Poslovni paketi su čist Dart, a platforme iza portova | [OfflineReviewStore](packages/domain/lib/src/repositories/offline_review_store.dart) i [DeviceGuideExport](packages/domain/lib/src/native_handoff.dart) nemaju Flutter/native importe. `domain`, `blocs`, `api_contract`, `api_mapping` i `api_client` ne biraju OS. Flutter UI ostaje u aplikacijama i namenskom UI paketu. |
| VM i browser provere zajedničkog koda | [verify.ps1](tool/verify.ps1) pokreće VM testove i, podrazumevano, Chrome testove paketa `domain`, `blocs` i `api_client`. Testovi HTTP klijenta proveravaju i mapiranje/ugovor. SQLite testovi koriste VM executor u testu; native import nije u biblioteci adaptera. |
| Browser backoffice je online i saopštava neuspeh | HTTP repozitorijum u backoffice composition root-u i poruka „Backoffice zahteva vezu sa serverom“ u [moderation_screen.dart](apps/backoffice/lib/presentation/moderation_screen.dart). |
| Poseban plugin u `plugins/`, član workspace-a | [plugin pubspec](plugins/device_guide_export/pubspec.yaml) i [workspace pubspec](pubspec.yaml). |
| Compose server, baza i demo podaci dostupni nezavisno od doba dana | [compose.yaml](compose.yaml), [seed](apps/server/db/02_seed.sql), startup [migracija](apps/server/lib/src/migrations.dart), [README](README.md) i [serverske provere](apps/server/README.md). Prijava pravi novu sesiju prema trenutnom serverskom vremenu; recenzije nemaju vremenski prozor koji bi onesposobio demo. |

## Bodovne stavke

| Stavka | Maksimum | Implementacija i dokaz | Šta pokazati uživo |
|---|---:|---|---|
| 1. Izbor klijenta i lokalni izvor | **4** | [README](README.md) neposredno objašnjava korisnika, trajanje prekida, potrebne radnje, više uređaja i razlog za online backoffice. [OfflineReviewRepository](packages/offline_data/lib/src/offline_review_repository.dart) čita i emituje SQLite; [ReviewBloc](packages/blocs/lib/src/review_bloc.dart) prati lokalni Stream. [Statusna traka](apps/mobile/lib/presentation/offline_scope.dart) pokazuje vezu, poslednje osvežavanje i razlog greške. Prijava, trajni profil i odjava su u [client_ui](packages/client_ui/lib/client_ui.dart). | Pregled i detalj online, prekid veze, neuspešno osvežavanje bez gubitka podataka, gašenje i offline pokretanje, offline odjava i drugi nalog. Objasniti promenu pri izboru Windows backoffice-a. |
| 2. Offline upis i jedan efekat | **5** | Drift transakcija upisuje optimistički prikaz i FIFO outbox; UUID i nepromenljivo telo nastaju pri enqueue-u. `_sendOperation` ponavlja isti zahtev. Serverski [SyncStore](apps/server/lib/src/sync.dart) i [KT3 šema](apps/server/db/03_offline.sql) čuvaju odgovor u istoj transakciji kao efekat, pod korisničkim ključem. `operationId` je u JSON telu, što specifikacija dopušta. Pravila ponavljanja, vremena, okidača i trajnog čuvanja ključa zapisana su u [KT3.md](KT3.md). | Upis bez mreže sa oznakom „Čeka slanje“, gašenje i pokretanje, povratak veze bez dugmeta za slanje, jedan serverski zapis. Isti zahtev dvaput daje isti odgovor; drugo telo sa istim ključem se odbija. |
| 3. Sukob, ista namera i odbijanje | **3** | Server zaključava red, proverava autora/stanje/verziju, razlikuje isti pending sadržaj od drugačije namere i vraća trenutnu serversku verziju. Klijent briše konačno odbijenu operaciju, vraća serverov zapis i trajno čuva razlog/tekst. [Globalna traka](apps/mobile/lib/presentation/offline_scope.dart) pokazuje razlog i van ekrana operacije; [inbox](apps/mobile/lib/presentation/sync_screen.dart) omogućava čitanje, kopiranje i potvrdu. | Dva telefona istog autora oba offline menjaju isti tekst sa iste verzije; redom vratiti vezu i dobiti konvergenciju/razlog. Ponoviti sa istom namerom. Posebno dva različita korisnika: offline autor i online urednik menjaju isti agregat uz očuvanje KT2 prava. |
| 4. Greške i oporavak | **3** | Transport/408/429/5xx i poslovno odbijanje imaju različite tokove. HTTP ima timeout, red trajni backoff i retry; auth zaustavlja slanje. Odjava zadržava samo originalni outbox. Lokalni tok, status, inbox i sesija pokrivaju nastavak nakon prekida/restarta. | Zaustavljen API, prekid tokom slanja, restart sa redom, offline odjava i drugi nalog, pa ponovna prijava prvobitnog autora. Pokazati čekajuće i odbijene operacije i razumljive poruke. |
| 5. Sopstveni native plugin | **5** | [Kotlin plugin](plugins/device_guide_export/android/src/main/kotlin/rs/raf/rma/device_guide_export/DeviceGuideExportPlugin.kt) koristi `PdfDocument` i SAF kroz [native writer](plugins/device_guide_export/android/src/main/kotlin/rs/raf/rma/device_guide_export/GuidePdfWriter.kt). [Dart kanal](plugins/device_guide_export/lib/device_guide_export.dart) je adapter čistog porta; [plugin README](plugins/device_guide_export/README.md) opisuje wire ugovor i ishode. Sve nepodržane platforme imaju eksplicitan fallback. Nema PDF/file-picker paketa sa pub.dev. Nastavni V11 koristi prečice, pa ovo nije njegova mogućnost. | Stvarno sačuvati PDF i otvoriti ga, zatim otkazati izbor. U Chrome-u prikazati nepodržanu mogućnost i nastavak rada. Objasniti zašto nema opšte storage dozvole i gde se mapira odbijeni pristup. Dodati novo polje od porta preko kanala i Kotlina do PDF-a/testa. |
| **Ukupni maksimum** | **20** | Sve stavke imaju odgovarajući kôd, dokumentovane odluke i ciljane provere. | Pun broj zavisi od rada demonstracije i razumevanja svakog člana. |

## Regresije koje čuvaju važne uslove

Nazivi su iz izvršivih testova, pa se dokaz može ponoviti i posle naredne izmene.

| Rizik | Test i lokacija |
|---|---|
| Gubitak podataka pri neuspelom refresh-u ili restartu | `cached stream survives failed refresh and process restart` u [SQLite testovima](packages/offline_data/test/offline_repository_test.dart). |
| Gubitak/dupliranje upisa kada odgovor servera ne stigne | `queued create survives restart and lost response; retry preserves key and has one effect` u istom fajlu. |
| Automatski nastavak reda bez ručnog osvežavanja | `restart automatically drains the saved outbox without a manual refresh` u istom fajlu. |
| Operacija koja se dovrši posle odjave vraća privatne podatke | `logout while an edit reads the cache cannot recreate private rows or enqueue a late edit` i `logout during request preserves outbox and discards late server response` u istom fajlu. |
| Mešanje naloga i neposlatih operacija | `logout removes private cache and drafts but keeps the original owner outbox isolated` u istom fajlu. |
| Odbijena izmena nestane pri promeni ekrana/restartu | `different concurrent edit rolls back to server and retains rejected text after restart` i UI test otvaranja/poništavanja trajnog obaveštenja u [offline_flow_test.dart](apps/mobile/test/offline_flow_test.dart). Odjava namerno briše odbijenu istoriju jer ona nije neposlata operacija. |
| Server potvrdi da recenzija ne postoji, a sledeći refresh padne | `a missing review is removed on rejection even when the next refresh fails` u SQLite testovima. Odgovor `review_not_found` odmah uklanja lokalni zapis, čuva razlog i pokušani tekst i ne zavisi od narednog uspešnog snapshot-a. |
| Kasni lokalni read pregazi noviji Stream | `a late local read cannot overwrite a newer database stream update` u [Bloc testovima](packages/blocs/test/review_bloc_test.dart). |
| Druga operacija pretekne prvi backoff ili FIFO zavisi od sata/UUID-a | `same timestamp keeps enqueue order and a transient failure holds later operations` u SQLite testovima. |
| Neuspešno brisanje nacrta sakrije uspešan upis | `offline draft and queued detail work even when draft cleanup fails` u [UI testovima](apps/mobile/test/offline_flow_test.dart). |
| Kasni nacrt pregazi tekst koji je korisnik već počeo da piše | `a late draft read never overwrites text already entered by the user` u istom fajlu. |
| Nova prijava se pomeša sa profilom prethodnog korisnika | `a token from another login never restores the previous offline owner` u [session testovima](packages/client_ui/test/session_gate_test.dart). |
| Odjava kaže da je uspela iako token ostaje na uređaju | `successful server logout cannot claim success when local deletion fails` u istom fajlu. |
| Kasni 401 stare prijave odjavi novu | Bearer i browser cookie regresije u [API client testovima](packages/api_client/test/review_api_test.dart). |
| Proxy HTML ili nepoznata JSON greška 503 pri pokretanju blokira važeći keš | API testovi zadržavanja statusa i session testovi privremenih HTTP grešaka potvrđuju obnovu proverenog profila; 401/403 i ostale 4xx greške ne otvaraju offline pristup. |
| Neuspela odjava ostavi zaustavljeni host prikazan kao aktivan | Session regresije za token, profil i neuspešan cleanup proveravaju recovery ekran, uklanjanje prethodnog hosta i owner-scoped „Ponovi odjavu“, uključujući kasni 401. |
| Istovremeni isti ključ napravi drugi efekat | `simultaneous retries commit one review and identical saved responses` u [stvarnim PostgreSQL testovima](apps/server/test/sync_integration_test.dart). |
| Stvarni sukob i ista namera | `different concurrent intentions conflict; the first commit wins`, `stale versions with the same pending intention succeed without a second effect` i autor/urednik konvergencija u istom fajlu. |
| Konflikt vrati pogrešan broj prijava | `hidden conflict preserves the authoritative report count without requiring another refresh` i `conflict waits for a concurrent report and returns its newly committed count` u istom fajlu. Broj prijava čita se posle dobijanja row lock-a. |
| Plugin lažno potvrdi sačuvanu datoteku ili izgubi razlog neuspeha | `waits for the native result before reporting success`, mapiranje pet ishoda, permission izuzetak i fallback u [10 testova kanala](plugins/device_guide_export/test/device_guide_export_test.dart). |
| Platforma bez native implementacije blokira ostatak aplikacije | `guest sees unavailable PDF export and can continue browsing` sa stvarnim adapterom u [plugin_fallback_test.dart](apps/mobile/test/plugin_fallback_test.dart). |

## Rezultat detaljne revizije

Revizija nije bila samo ponovno pokretanje starih testova. Dodatim regresijama provereni su i ispravljeni sledeći rubni slučajevi:

- lokalni upis započet pre odjave ne može posle čišćenja da vrati privatne redove ili doda kasnu operaciju;
- profil prethodnog korisnika ne može da se spoji sa tokenom nove prijave pri offline pokretanju;
- neuspešno lokalno brisanje ne daje lažnu potvrdu uspešne odjave, a korumpiran profil ili greška čišćenja ne sprečavaju uklanjanje isteklih kredencijala;
- zakašnjeli rezultat lokalnog čitanja ne prepisuje noviji Stream, a zakašnjeli nacrt ne prepisuje tekst koji je korisnik počeo da unosi;
- već sačuvana recenzija ne zaključava formu ako naknadno brisanje nacrta ne uspe; offline poruka potvrđuje lokalno čuvanje umesto da unapred tvrdi da je server primio izmenu;
- razlog odbijanja se trajno vidi i van ekrana recenzije, a potvrda „U redu“ ga uklanja iz trake i inbox-a;
- konflikt sakrivene recenzije sadrži stvarni broj prijava i pri konkurentnoj trećoj prijavi; broj se čita u novom SQL upitu pošto je row lock dobijen;
- potvrđeno serversko brisanje recenzije odmah uklanja njen lokalni prikaz čak i kada sledeći snapshot ne uspe.

Završna provera 18. 12. 2026. pokrenuta je iz korena preko `.\tool\verify.ps1`, sa uključenim browser testovima i podešenom zasebnom PostgreSQL test bazom. Skripta je završila izlazom **0** i porukom „Sve provere su uspešno završene“.

| Provera | Rezultat |
|---|---|
| Formatiranje Dart izvora | **80 fajlova, 0 potrebnih izmena** |
| Analyzer celog workspace-a | **Nema problema** |
| Zajednički domen | **12/12 na VM-u i 12/12 u Chrome-u** |
| Zajednički Bloc, uključujući zastareli lokalni rezultat naspram novijeg Stream-a | **7/7 na VM-u i 7/7 u Chrome-u** |
| HTTP klijent i ugovor/mapiranje, uključujući kasni 401 i neispravne JSON/HTML odgovore | **8/8 na VM-u i 8/8 u Chrome-u** |
| Serverski suite nad stvarnim PostgreSQL-om, uključujući konkurentne upise i oba slučaja broja prijava | **14/14 prolazi, bez preskočenih SQL provera** |
| HTTP tok nad pokrenutim Compose serverom i bazom | **Health `ok`, KT3 HTTP smoke uspešan**: prijava, replay ključa, jedan efekat, sukob/ista namera, omiljeni i moderacija. Probna recenzija je arhivirana, omiljeni vraćen na početnu vrednost, a demo servisi ponovo zaustavljeni. |
| SQLite, uključujući restart, izgubljen odgovor, automatsko slanje, odjavu tokom upisa i odbijeni 404 uz neuspešan refresh | **13/13 prolazi** |
| Sesije na native VM test okruženju, uključujući hash profila, privremene HTTP kvarove i ponavljanje neuspele odjave | **23 prolazi; 1 browser-specifičan test namerno preskočen na VM-u** |
| Ugovor native plugina, ishodi i fallback | **10/10 prolazi** |
| Mobilni UI, uključujući 4 testa offline forme/obaveštenja i plugin fallback | **9/9 prolazi** |
| Backoffice UI | **2/2 prolazi** |
| Android debug APK iz poslednjih izvora | **Build uspešan**, preko `tool/build_android.ps1 -NoPub`; ažuriran `apps/mobile/build/app/outputs/flutter-apk/app-debug.apk`. |
| Mobilni web iz poslednjih izvora | **Build uspešan**, uključujući Wasm dry run; ažuriran `apps/mobile/build/web`. |

Jedini namerno preskočen test u ovom pokretanju je sesijski slučaj namenjen isključivo browser `HttpOnly` kolačiću, jer se Flutter UI suite ovde izvršava na VM-u. SQL provere nisu preskočene. Dodatni Flutter UI test u Chrome-u ima posebno objašnjeno ograničenje lokalnog SDK test servera u [KT3.md](KT3.md), koje ne pogađa standardnu skriptu niti web build. Izgradnja Android i web artefakata proverava se odvojeno od ove skripte.

Pre objavljivanja `2267774`, 23. 12. 2026, ponovljena je cela `tool/verify.ps1` provera, uključujući VM, Chrome i UI testove, sa izlazom **0**. U tom pozivu SQL slučajevi bili su preskočeni jer DB promenljive nisu bile podešene; zato je istog dana odvojeno izvršen kompletan serverski suite nad zasebnim PostgreSQL kontejnerom: **14/14 prolazi, bez preskočenih SQL testova**. Probni kontejner je potom uklonjen. Sesijski browser-only UI slučaj ostaje namerno preskočen na VM-u. HTTP smoke i Android/web build iz gornje tabele potvrđeni su 18. 12; nisu ponavljani za naknadne izmene dokumentacije.

## Ponovljive provere i uslovi za maksimum

Pokretanje iz čistog klona, demo nalozi i serverske adrese su u [README-u](README.md). Celokupni tok odbrane, pravila i odbačene alternative su u [KT3.md](KT3.md). Centralna provera je `.\tool\verify.ps1`; bez `-SkipBrowser` uključuje i čiste Dart Chrome testove. Stvarni SQL testovi traže zasebnu test bazu prema [serverskom README-u](apps/server/README.md); bez nje su eksplicitno preskočeni i takav rezultat nije dokaz stvarnog SQL ponašanja. HTTP provera je `dart run apps/server/tool/kt3_smoke.dart` dok Compose radi.

Za sve bodove treba demonstrirati svaku tačku koju nastavnik izabere, a ne samo prikazati zeleni zbir testova. Oba člana treba da znaju gde su lokalni izvor, ključ, retry odluka, verzija, rollback, trajni razlog, port, kanal i native kôd; treba da mogu da objasne svaku tematsku odluku i odbačenu mogućnost. Mala izmena uživo mora da prođe kroz iste slojeve i odgovarajuće testove.

Predaja se ocenjuje prema stanju `main` koje je stiglo na GitHub do 23. 12. 2026. u 23:59:59. Programski deo i završna dokumentacija predaju se kroz istu Git istoriju. Maksimum zavisi i od demonstracije i razumevanja oba člana, pa se ne može garantovati samo pregledom koda ili zelenim testovima.
