# Provere KT3 servera

Na Windows računaru čiji antivirus presreće TLS, Linux builder možda ne poznaje lokalni CA koji Windows već prihvata. Pomoćna skripta koristi javni Avast sertifikat iz Windows trusted-root skladišta (ili eksplicitni PEM preko `-TrustedCaPath`) samo u build fazi, preko BuildKit secret-a. TLS provera ostaje uključena; projektni Dockerfile, runtime image i `.env` ne dobijaju taj sertifikat:

```powershell
./apps/server/tool/start_compose.ps1 -EnvFile .env.example -ProjectName device-guide-kt3
```

Za sopstvenu konfiguraciju koristiti `-EnvFile .env`. Skripta ne menja konfiguracioni fajl. Na računarima bez dodatnog CA koristi standardni Docker Compose build.

Iz korena repozitorijuma pokrenuti sistem prema centralnom README-u, pa:

```powershell
dart run apps/server/tool/kt3_smoke.dart
```

Opcioni argument je API URL, npr. `http://localhost:8080`. HTTP provera koristi postojeće demo naloge, napravi recenziju sa jedinstvenim ID-em i na kraju je arhivira. Postojeće recenzije ne menja; omiljeni uređaj vraća na zatečeno stanje. Proverava prijavu, guest snapshot, duplikate i promenjeno telo sa istim ključem, sukob, istu nameru, omiljene uređaje i sukob autora sa urednikom. Testne operacije ostaju u istoriji idempotentnosti.

Testovi nad pravim PostgreSQL-om kreiraju i uklanjaju posebnu bazu, bez menjanja demo baze. Nalog mora imati pravo `CREATE DATABASE`:

```powershell
$env:KT3_TEST_DB_HOST = '127.0.0.1'
$env:KT3_TEST_DB_PORT = '55433'
$env:KT3_TEST_DB_USER = 'kt3'
$env:KT3_TEST_DB_PASSWORD = 'kt3-test-local-only'
dart test apps/server/test --reporter expanded
```

Za odvojenu lokalnu test bazu:

```powershell
docker run --detach --name device-guide-kt3-tests --publish 127.0.0.1:55433:5432 --env POSTGRES_DB=postgres --env POSTGRES_USER=kt3 --env POSTGRES_PASSWORD=kt3-test-local-only postgres:17-alpine
```

Bez `KT3_TEST_DB_HOST` SQL testovi su označeni kao preskočeni; ostale provere ostaju aktivne.

SQL provere pokrivaju i odbijanje offline izmene recenzije koja je u međuvremenu sakrivena: odgovor sukoba sadrži stvarni broj prijava i odgovara snapshot-u. Poseban test zadržava row lock tokom treće prijave i dokazuje da server posle čekanja vraća novopotvrđeno stanje, umesto broja prijava iz starog SQL snapshot-a.

KT3 šema dodaje se automatski pri pokretanju servera i na postojećem KT2 volumenu. `db/03_offline.sql` je i ekvivalentna ručna migracija. Nije potrebno brisati Docker volumen. Ključevi idempotentnosti i sačuvani odgovori čuvaju se trajno uz nalog. Serversko vreme određuje nastanak recenzije. Izmene pending recenzija koriste verziju i prvo prihvaćeno pisanje; ista pending namera uspeva bez drugog efekta. Za omiljene uređaje poslednja primljena namera `selected` određuje stanje.
