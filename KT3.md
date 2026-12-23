# KT3 – rad bez mreže

## Izbor klijenta i obim

Offline klijent je mobilna Android aplikacija. Korisnik može ostati bez mreže u prodavnici ili tokom putovanja, nekoliko minuta ili sati, dok bira uređaj i zapisuje iskustvo. Mora da vidi već preuzete recenzije i detalje, sačuva omiljeni uređaj, nacrt i pripremi recenziju ili izmenu svoje recenzije na proveri. Isti nalog može koristiti više telefona; urednik istovremeno odlučuje o objavljivanju iz backoffice-a.

Backoffice na Windowsu i u pregledaču radi online: uredniku su potrebne sveže prijave i konačna serverska odluka o dozvoljenim prelazima. Pri neuspelom zahtevu jasno prikazuje da zahteva vezu i nudi novi pokušaj. Javni Jaspr veb pripada sledećoj kontrolnoj tački.

Katalog je lokalno ugrađen u aplikaciju. Pregled recenzija i njihov detalj čitaju isključivo SQLite preko `OfflineReviewStore.watchReviews()` i zajedničkog `ReviewBloc` koji sluša taj tok. `watchReview()` je dostupan i kao port za izdvojen detalj. Mrežni odgovor se prvo transakciono upisuje u bazu; ekran ne prikazuje HTTP odgovor direktno. Prekid veze i neuspešno osvežavanje ne uklanjaju postojeće podatke. Bez prethodnog učitavanja prazna baza znači da recenzije još nisu preuzete.

## Paketi i tok podataka

- `domain`: čist Dart port za lokalne tokove, nacrte, red slanja i native PDF izvoz.
- `blocs`: čist Dart `ReviewBloc`, prati lokalni tok; ostali adapteri i dalje rade za KT1/KT2 testove.
- `offline_data`: čist Dart drift model, generisana šema, repozitorijum, transakcije i sinhronizacija. Nema Flutter, `dart:io` ni native importa u biblioteci. Testovi baze koriste VM adapter.
- `apps/mobile/lib/data/offline_host.dart`: bira native SQLite executor u pozadinskom isolate-u, application-support direktorijum i lifecycle okidače.
- `api_contract`, `api_mapping`, `api_client`: zajednički HTTP ugovor, mapiranje i transport.
- `plugins/device_guide_export`: sopstveni MethodChannel i Kotlin PDF implementacija.

SQLite fajl `device-guide-kt3.sqlite` je u privatnom application-support direktorijumu. Šema verzije 1 uvodi keš recenzija, omiljene, nacrte, metadata, outbox i trajna odbijanja. KT2 nije imao lokalnu bazu, pa nema stare lokalne šeme za migraciju. Generisani `database.g.dart` je deo projekta. Posle izmene šeme generiše se iz `packages/offline_data` komandom `dart run build_runner build`; buduće promene zahtevaju povećanje verzije i migraciju.

## Sesija, keš i odjava

Token i profil naloga su u bezbednom skladištu platforme, u odvojenim ključevima. Ponovno pokretanje bez mreže dopušta prethodni nalog samo do već potvrđenog isteka sesije (podrazumevano četiri sata, `SESSION_TTL_SECONDS`). Nova prijava i produženje sesije zahtevaju server. Server uvek proverava token i prava; lokalni profil ne daje serversko ovlašćenje.

Profil sadrži otisak odgovarajućeg tokena, bez samog tokena. Ako se prekine ažuriranje dva odvojena secure-storage ključa, token novog naloga zato ne može da otvori keš ili red prethodnog profila. Pri isteku sesije nova prijava čeka završetak čišćenja. Upis koji je već započeo lokalni read pre odjave proverava suspendovano stanje i u svojoj transakciji, pa ne može naknadno da vrati obrisane privatne podatke ili ubaci novu operaciju.

Privremena serverska greška pri pokretanju (5xx, 408 ili 429, uključujući HTML odgovor posrednog servera) dopušta obnovu prethodno potvrđenog profila uz iste provere tokena i isteka. Odgovori 401/403 ne dopuštaju takav pristup; ostale 4xx greške takođe ne pokreću offline obnovu. HTTP status se zadržava i kada odgovor nije u očekivanom JSON formatu.

Keš traje do odjave/isteka prijave; nema vremenskog brisanja tokom aktivne sesije. Stari podaci mogu biti zastareli, zato su stanje veze i vreme poslednjeg uspešnog osvežavanja stalno vidljivi, uključujući detalj i formu. Traka vodi na „Slanje i obaveštenja“, gde su ručni pokušaj, čekajuće i odbijene operacije. Osvežavanje bez servera zadržava keš i razlog greške.

Odjava ne čeka slanje reda. Zaustavlja sinhronizaciju i briše privatni keš, nacrte, istoriju odbijanja i podatke prijave; izuzetak su neposlate operacije koje ostaju vezane za prvobitnog vlasnika. Offline odjava kaže da je nalog odjavljen na uređaju i da server nije potvrdio opoziv. Sesija na serveru ističe prema svom roku. Kod isteka prijave važi isto čuvanje neposlatog reda. Posle ponovne online prijave istog korisnika njegove optimističke vrednosti se obnove iz reda i slanje se nastavlja.

Ako lokalno čišćenje odjave ne uspe, aplikacija prikazuje „Ponovi odjavu“ i zadržava provereni identitet samo za taj pokušaj čišćenja. Zaustavljeni klijent se više ne prikazuje kao upotrebljiva prijavljena sesija; novi login i gost nisu dostupni dok odjava ne uspe. Ponavljanje može očistiti podatke prvobitnog vlasnika i posle zatvaranja njegovog prethodnog ekrana, a neposlate operacije ostaju sačuvane.

Svi lokalni upiti i operacije imaju scope korisnika; gost ima poseban scope i samo javne podatke. Drugi nalog ne vidi niti šalje tuđ red, nacrte ili odbijanja. Zakašnjeli odgovori suspendovanog repozitorijuma se ignorišu. Pri gašenju aplikacije bez odjave keš se zadržava, da sledeće offline pokretanje može da ga koristi.

## Offline upisi i red

Dozvoljeno bez mreže:

1. „Sačuvaj nacrt“ čuva i nepotpun tekst lokalno; forma ga vraća pri narednom otvaranju. Nacrt se ne šalje automatski. Za slanje je potrebna domenska validacija.
2. „Pošalji na proveru“ čuva validnu recenziju, a „Sačuvaj izmene“ izmenu svoje pending recenzije. Lokalni prikaz i outbox upisuju se u istoj transakciji i prikazuju „Čeka slanje“.
3. „Sačuvaj omiljeni“ čuva željeno stanje omiljenog uređaja i operaciju u istoj transakciji.

Prijavljivanje tuđe recenzije, moderacija, nova prijava i promena tuđih podataka zahtevaju server. Jedan entitet može imati samo jednu neposlatu operaciju; dugmad izmena i omiljenih su tada onemogućena. Korisnik može sačuvati zaseban nacrt dok čeka.

UUID entiteta i UUID operacije nastaju pri lokalnom upisu. Outbox trajno čuva nepromenljivo telo, vlasnika, FIFO redosled, broj pokušaja i sledeći termin. Ponovljeni pokušaj koristi identičan ključ i telo. Nema automatskog brisanja reda zbog broja pokušaja.

Okidači su početak rada/povratak u aplikaciju, upis u red, ručno osvežavanje i periodična provera svakih 15 sekundi dok aplikacija radi. Posle gašenja red se nastavlja pri sledećem pokretanju; nije obećano slanje dok je proces ugašen. Tajmer ujedno detektuje povratak veze. Slanje ide redom, jedno po jedno.

HTTP timeout je šest sekundi (prijava dvadeset). Ponovljive greške su transport/timeout, HTTP 408, 429, 5xx i privremeno zauzet ključ; odlaganje je 5, 10, 20, 40, 80, 160, najviše 300 sekundi. Sledeći pokušaj pada na prvu periodičnu proveru posle tog termina. Ručni pokušaj/povratak u aplikaciju može pokušati odmah. 401 zaustavlja slanje do ponovne prijave. Konačni sukob, validacija, zabrana ili nepostojeći zapis uklanjaju operaciju iz reda i ostavljaju trajno obaveštenje.

## Server: jedan efekat i sukob

`GET /api/sync` vraća snapshot recenzija vidljivih nalogu i njegovih omiljenih. Gost vidi samo objavljene recenzije. `POST /api/sync` prima `operationId`, `kind`, `entityId`, opcionu `baseVersion` i `payload`.

Server u PostgreSQL transakciji zaključava par korisnik/ključ, proverava kanonski otisak zahteva i upisuje promenu zajedno sa statusom i telom odgovora. Isti korisnik, ključ i telo vraćaju isti sačuvan odgovor, bez novog efekta. Drugo telo sa istim ključem se odbija. Ključevi se čuvaju trajno uz nalog, bez TTL-a, tako da i dugo ugašen uređaj može bezbedno da ponovi zahtev. Poslovno odbijanje je takođe sačuvano. Izgubljen odgovor posle serverskog commita zato ne pravi duplikat.

Serversko UTC vreme određuje nastanak i moderaciju recenzije; sat telefona služi prikazu/redosledu lokalnog reda i rasporedu ponavljanja, a ne pobedniku sukoba. Svaka serverska promena recenzije povećava verziju, uključujući KT2 putanje za izmenu, prijavu i moderaciju.

Pravilo za recenziju je **prva prihvaćena dozvoljena izmena**: edit šalje verziju koju je korisnik video. Ako se server u međuvremenu promenio, drugačija namera dobija `sync_conflict` sa trenutnim serverskim zapisom. Ista namera znači isti naslov, tekst i ocenu, uz recenziju koja je i dalje na proveri; to je uspeh i pri staroj verziji, bez drugog efekta. Isti tekst uz promenjeno stanje (npr. urednik je već objavio) je sukob, jer izmena više nije dozvoljena.

Za omiljene važi poslednja primenjena serverska vrednost `selected`; slanje željenog stanja sprečava da ponavljanje slučajno obrne izbor. Kod istovremenih zahteva merodavan je redosled primene u serverskim transakcijama.

Pri odbijanju klijent transakciono vraća serversko stanje, briše operaciju i čuva razlog i korisnikov pokušani tekst. Obaveštenje ostaje posle navigacije i restarta, do „U redu“ ili odjave/isteka prijave. Tekst se može kopirati za novu recenziju/nacrt. Nakon slanja uvek sledi snapshot, pa i replay starog sačuvanog odgovora završava aktuelnim stanjem. Drugi uređaj konvergira nakon svog osvežavanja ili naredne automatske provere.

Globalna traka prikazuje i konkretan razlog poslednje odbijene izmene, čak i na katalogu; dodirom se otvara trajni inbox. Kada server potvrdi da recenzija više ne postoji (`review_not_found`), lokalni zapis uklanja se odmah uz odbijanje, a razlog i pokušani tekst se zadržavaju. Za taj rollback nije potrebno da naredno osvežavanje uspe. Serverski konflikt za sakrivenu recenziju vraća i stvarni broj prijava, pročitan tek posle dobijanja zaključavanja reda.

## Sopstveni mobilni plugin

Na kartici uređaja „Sačuvaj vodič (PDF)“ prolazi kroz `DeviceGuideExport` port do sopstvenog Kotlin plugina. Android `PdfDocument` crta Unicode tekst i stranice; `ACTION_CREATE_DOCUMENT` otvara sistemski izbor lokacije. PDF radi i bez mreže. Rezultat „sačuvan“ se vraća tek kada je upis završen. Nema postojećeg PDF/share paketa niti nastavnih prečica.

Storage dozvola nije potrebna: korisnik dodeljuje pristup jednoj datoteci kroz sistemski dijalog. Otkazivanje, odbijen pristup lokaciji, nepodržana platforma i greška imaju različite razumljive poruke, a ostatak aplikacije nastavlja da radi. iOS/Windows/macOS/Linux/web imaju eksplicitan Dart fallback. Ugovor kanala i ručna native provera opisani su u [plugin README-u](plugins/device_guide_export/README.md).

Za odbranu na platformi bez implementacije pokrenuti mobilni prikaz u Chrome-u: iz `apps/mobile` izvršiti `flutter run -d chrome --web-hostname localhost --web-port 8081` (backoffice ne treba istovremeno da zauzima taj port). Izabrati „Nastavi bez prijave“, otvoriti uređaj i izabrati „Sačuvaj vodič (PDF)“. Pojavljuje se poruka da mogućnost nije dostupna, dok ostatak aplikacije nastavlja da radi. Web koristi zaseban online HTTP host bez native SQLite importa; Android ostaje izabrani offline klijent. Podrazumevani web API je `localhost:8080`, uz serverom dozvoljeni origin `localhost:8081`.

## Pokretanje i provere

Početak je isti kao KT2: kopirati `.env.example` u `.env`, `docker compose up -d --build`, `flutter pub get`, pa `flutter run` iz `apps/mobile` na Android emulatoru i `apps/backoffice` na Windowsu ili Chrome-u. Server automatski dodaje KT3 migraciju i postojećem KT2 volumenu; ne treba brisati bazu.

Na ovom računaru Avast koristi sopstveni pouzdani CA koji Linux build kontejner ne poznaje. Za taj slučaj postoji [bezbedan Compose helper](apps/server/README.md). Trenutna demonstracija koristi `-EnvFile .env.example -ProjectName device-guide-kt3`; za njeno zaustavljanje/podizanje takođe proslediti `--env-file .env.example -p device-guide-kt3` svakoj `docker compose` komandi. Helper prenosi javni pouzdani CA samo builder-u i ne isključuje proveru TLS-a.

Ako Pixel emulator ostane na početnom ekranu zbog grafičkog backend-a, za debug proveru iz `apps/mobile` koristiti `flutter run -d emulator-5554 --enable-software-rendering --no-enable-impeller`. To je opcija pokretanja emulatora; aplikacija ne isključuje Impeller u manifestu. Na ovom emulatoru potvrđen je stvarni izvoz PDF-a u Downloads kroz native sistemski dijalog.

Demo nalozi i adrese su u [README-u](README.md). Novi KT3 zapisi i testovi ne zavise od doba dana. Za dva telefona koristiti dva emulatora i isti `mobile4@example.test` nalog, ili jedan telefon i urednika `editor@example.test` u backoffice-u.

```powershell
.\tool\verify.ps1
dart run apps/server/tool/kt3_smoke.dart
```

`verify.ps1` proverava format, analyzer, VM testove, SQLite testove, UI sesije/forme i plugin; browser proveru zajedničkih paketa moguće je izostaviti opcijom `-SkipBrowser`. SQL testovi zahtevaju posebnu test bazu; komande i HTTP provere su u [serverskom README-u](apps/server/README.md). Offline DB testovi pokrivaju restart, izgubljen odgovor, identičan retry, trajno odbijanje, odjavu tokom slanja i izolaciju vlasnika.

Dodatni `plugin_fallback_test.dart` proveren je i u Chrome-u. Lokalni Flutter 3.47.7 na Windowsu ima grešku separatora putanje u CanvasKit test serveru; za tu dodatnu proveru korišćena je privremena ispravka test okruženja i SDK je zatim vraćen. To ne pogađa web build aplikacije, VM testove niti standardne Dart browser provere iz `verify.ps1`.

## Ponovljiva demonstracija

1. Prijaviti `mobile4`, sačekati „Server dostupan“, otvoriti recenzije i detalj. Proveriti vreme osvežavanja.
2. Zaustaviti samo API (`docker compose stop server`). Osvežiti: sadržaj ostaje, traka pokazuje razlog. Napisati i sačuvati nacrt, izaći i vratiti se na formu.
3. Poslati novu recenziju. Lista i detalj pokazuju „Čeka slanje“, a „Slanje i obaveštenja“ trajnu operaciju. Ugasiti proces aplikacije i pokrenuti ga bez servera: sesija, podaci i red su sačuvani do isteka sesije.
4. Pokrenuti API (`docker compose up -d server`). Periodična ili ručna provera šalje isti ključ. Red se prazni, u backoffice-u postoji jedan zapis. HTTP smoke proverava i dva ista zahteva i drugo telo sa istim ključem.
5. Za stvarni sukob prijaviti isti autorski nalog na dva telefona/emulatora i na oba otvoriti istu pending recenziju sa istom verzijom. Na oba isključiti Wi-Fi i mobilne podatke, pa na prvom sačuvati izmenu A, a na drugom različitu izmenu B. Server ostaje uključen. Vratiti vezu samo prvom i sačekati da A izađe iz reda, pa vratiti vezu drugom: B se odbija, prikaz vraća na A i razlog ostaje u obaveštenjima. Osvežiti oba i proveriti isti sadržaj. Za dokaz **dva različita korisnika**: dok je autorov telefon bez mreže sa neposlatom izmenom, drugi korisnik – urednik – u online backoffice-u odobri istu recenziju. Vratiti vezu autoru: serverska verzija pobedi, a autor dobija razlog odbijanja. Drugi mobilni nalog ne dobija pravo da menja tuđi tekst; KT2 prava ostaju na snazi.
6. Ponoviti sa oba telefona istog autora bez mreže i identičnim naslovom, tekstom i ocenom na istoj verziji dok recenzija ostaje pending. Vratiti vezu prvo jednom pa drugom: obe operacije uspevaju i oba telefona posle osvežavanja vide isti sadržaj, bez drugog efekta. Serverski testovi proveravaju sukob, istu nameru i istovremene zahteve.
7. Ugasiti aplikaciju dok operacija čeka ili dok se šalje. Ponovo pokrenuti: ključ ostaje isti. Automatizovani DB test simulira uspešan upis servera čiji je odgovor izgubljen.
8. Offline napraviti operaciju, odjaviti se, vratiti API i prijaviti drugi nalog. Tuđa operacija i privatni podaci nisu vidljivi niti poslati. Ponovo prijaviti prvobitnog autora i sačekati slanje.
9. Otvoriti PDF vodič: izabrati lokaciju i potvrditi upis, zatim ponoviti i otkazati. Otvoriti sačuvani PDF, proveriti č/ć/ž/š/đ. Testovi kanala pokrivaju i odbijeni pristup i nepodržanu platformu.

Programski deo objavljen je na `main` zaključno sa `2267774`; stvarni raspored commitova i završna dokumentacija opisani su u [pregledu realizacije](PLAN_KOMITOVA_KT3.md).

## Odluke i odbačene mogućnosti za odbranu

Oba člana treba da objasne razlog izbora iz teme, pokažu odgovarajući kôd i obrazlože bar jednu odbačenu mogućnost. Tabela je priprema za razgovor; ne zamenjuje demonstraciju.

| Odluka | Izabrano rešenje i razlog | Odbačena mogućnost i razlog |
|---|---|---|
| Ko radi bez mreže | Android korisnik nosi katalog i iskustva u prodavnicu ili na put; može nekoliko sati da priprema svoj tekst. | Offline backoffice: uredničke odluke traže sveže stanje prijava i recenzija, a korisnikov telefon češće ostaje bez veze. |
| Izvor podataka | SQLite/drift i Stream; pregled i detalj dobijaju i postojeće podatke i naknadne promene iz istog izvora. | HTTP rezultat direktno na ekranu ili samo memorijski keš: prekid veze i gašenje procesa bi prekinuli pregled i izgubili podatke. |
| Sadržaj i trajanje keša | Poslednji snapshot dozvoljenih recenzija, omiljeni, lokalni nacrti i red. Recenzije nisu budući raspored, pa nema posebnog prozora „koliko dana unapred“. Keš traje do odjave/isteka sesije. | Neograničen privatni keš posle odjave ili isteka: na deljenom telefonu ostali bi podaci prethodne prijave i zastarele uloge. |
| Dozvoljeni offline upisi | Sopstvena pending recenzija, nova recenzija i omiljeni; korisnik priprema svoju nameru, server je naknadno proverava. | Offline moderacija i prijavljivanje sadržaja: stanje i pravo na takvu akciju zavise od najnovijih podataka servera. |
| Merodavno vreme | Serversko UTC vreme određuje nastanak i moderaciju; verzija određuje sukob. Lokalni sat služi prikazu i rasporedu ponavljanja. | Pobeda prema satu telefona: korisnik može imati netačan sat, pa vreme ne bi pouzdano određivalo koja je izmena važila. |
| Okidači slanja | Pokretanje, povratak u aplikaciju, upis, ručni pokušaj i tajmer od 15 s dok proces radi. | Oslanjanje samo na dugme „Pošalji“: posle vraćanja veze korisnik bi morao da se seti reda. OS background posao nije potreban za obećani obim; gašenje procesa čuva red, a sledeće pokretanje nastavlja slanje. |
| Ponavljanje i ključ | Sačuvana nepromenljiva operacija, isti UUID pri svakom pokušaju, trajni serverski odgovor bez TTL-a. Privremene greške imaju ograničeno odlaganje; konačna odbijanja izlaze iz reda. | Novi ključ pri svakom pokušaju ili brisanje serverskog ključa posle jednog dana: izgubljen odgovor ili dugo ugašen telefon mogli bi da naprave drugi efekat. Beskonačno ponavljanje poslovne zabrane ne može je rešiti. |
| Pravilo sukoba | Prva prihvaćena dozvoljena izmena uz očekivanu verziju; identičan sadržaj je ista namera samo dok je recenzija pending. | Poslednja izmena uvek pobeđuje: stari telefon bi mogao da pregazi noviji tekst ili uredničku odluku da je recenzija objavljena. |
| Odbijanje i sledeći korak | Baza čuva razlog i pokušani tekst posle navigacije/restarta; korisnik može da ga kopira u novi nacrt. Pri odjavi se i ta privatna istorija briše. | Samo snackbar ili tiho vraćanje vrednosti: korisnik koji je promenio ekran ili ugasio aplikaciju ne bi znao da izmena nije prihvaćena. |
| Odjava sa redom | Odjava ne čeka mrežu; red ostaje izolovan pod prvobitnim vlasnikom do njegove nove prijave, a privatni keš i prijava se brišu. | Čekanje da ceo red stigne na server: offline korisnik se ne bi mogao odjaviti. Tiho brisanje reda bi izgubilo njegov rad. |
| Mogućnost uređaja | Sopstveni Kotlin `PdfDocument` i sistemski izbor jedne datoteke; potvrđujemo stvarni upis i rad bez servera. | Nastavna prečica i gotov pub.dev PDF/file-picker paket ne ispunjavaju stavku sopstvenog plugina. Deljenje linka ne ostavlja korisniku isti offline vodič. |
| Dozvole i platforme | SAF daje pristup samo izabranoj datoteci, bez opšte storage dozvole. Nepodržane platforme imaju eksplicitan Dart fallback i nastavak rada. | Široka dozvola za skladište nepotrebna je za jednu korisnički izabranu datoteku. Poziv nepostojećeg native kanala bez fallback-a dao bi grešku koju novi pokušaj ne rešava. |
| Veza Dart/native | Jedan MethodChannel API za mali dokumentovan zahtev i iscrpno mapirane ishode; port u domenu nema Flutter ili Android tipove. | Pigeon je takođe dozvoljen, ali za ovaj jedan poziv ručni kanal izbegava dodatnu generaciju. Uslov je da se pri izmeni zajedno usklade dokumentovan ugovor, Dart mapa, Kotlin parser i test. |

Ako bi offline klijent postao Windows backoffice, zadržali bismo domenski model, čiste portove i serversko odlučivanje. Native SQLite host bi se povezao sa desktop aplikacijom, a red bi dobio smislen urednički upis, npr. moderaciju uz očekivanu verziju i nova serverska pravila. Samo zamena ekrana nije dovoljna: trenutni mobilni adapter namerno zabranjuje moderaciju. Mobilna aplikacija bi tada mogla koristiti online HTTP adapter; browser backoffice bi ostao online, a mobilni native plugin bi i dalje bio obavezan.

Za malu izmenu plugina oba člana treba da umeju da dodaju polje redom kroz `DeviceGuideDocument`, mapu u `ChannelDeviceGuideExport`, Kotlin `GuideDocument.from`, `GuidePdfWriter`, poziv sa ekrana i test poruke. Za promenu pravila sinhronizacije treba da pronađu klasifikaciju grešaka, raspored ponavljanja, serversko poređenje verzija i test sukoba/iste namere.
