# Native PDF export

Sopstveni plugin za čuvanje vodiča za uređaj. Android implementacija pravi PDF
pomoću `android.graphics.pdf.PdfDocument`; `ACTION_CREATE_DOCUMENT` otvara sistemski
izbor lokacije. Ne koristi PDF ili file-picker paket sa pub.dev i ne zahteva pristup
celom skladištu telefona. Izvoz radi i kada nema veze sa serverom.

## Put kroz slojeve

`DeviceGuideExport` i `DeviceGuideDocument` su čist Dart ugovor u `packages/domain`.
Mobilna aplikacija bira `NativeDeviceGuideExport`, koji šalje zahtev preko
`MethodChannel('rs.raf.rma/device_guide_export')`. Kotlin klasa
`DeviceGuideExportPlugin` prima `exportDeviceGuide`, otvara sistemski dijalog i
predaje podatke nativnom `GuidePdfWriter`. Generisanje i upis rade izvan UI niti.

Zahtev sadrži `title`, `category`, `description`, listu `tips` i predloženi `fileName`.
Kanal vraća jedan ishod:

| Kanal | Dart | Značenje |
| --- | --- | --- |
| `saved` | `ExportResult.saved` | PDF je upisan i izlazni tok zatvoren. |
| `cancelled` | `ExportResult.cancelled` | Korisnik je zatvorio izbor lokacije. |
| `permission_denied` | `ExportResult.permissionDenied` | Izabrani provajder nije dozvolio upis. |
| `unsupported` | `ExportResult.unsupported` | Nema odgovarajuće aktivnosti ili implementacije. |
| `failed` | `ExportResult.failed` | Dokument nije mogao da se sačuva. |
| druga vrednost | `ExportResult.unknown` | Aplikacija ne prepoznaje ishod. |

Android čuva otvoren zahtev tokom promene orijentacije. Istovremeni drugi izvoz
dobija grešku `busy`. Ne tvrdi se da je dokument sačuvan samo zato što je dijalog
otvoren. Prekid procesa zatvara tok izvoza; korisnik po ponovnom pokretanju ponovo
bira izvoz.

Za iOS, Windows, macOS, Linux i web eksplicitno se registruje Dart rezervni put
koji vraća `unsupported`. To se prikazuje korisniku umesto pozivanja kanala koji
nema prijemnik. Nativna implementacija je Android/Kotlin.

## Provera i odbrana

Iz korena projekta: `flutter test plugins/device_guide_export/test`.

Na Android emulatoru ili telefonu otvoriti uređaj, izabrati „Sačuvaj vodič (PDF)“,
odabrati Downloads i sačuvati. Otvoriti PDF u aplikaciji za dokumente i proveriti
naslov, kategoriju, opis i savete. Ponoviti bez servera i zatim odustati iz dijaloga.
Za pokretanje na platformi bez native implementacije iz korena otvoriti drugi terminal
(backoffice tada ne treba da zauzima isti port):

```powershell
Set-Location apps/mobile
flutter run -d chrome --web-hostname localhost --web-port 8081
```

Izabrati „Nastavi bez prijave“, otvoriti uređaj i „Sačuvaj vodič (PDF)“.
Web aplikacija radi online kroz HTTP adapter i eksplicitni plugin fallback kaže da
izvoz nije dostupan; katalog i recenzije nastavljaju da rade. Browser koristi
`localhost:8080` za API i origin `localhost:8081` koji server dozvoljava. Android
i dalje koristi native SQLite offline host i Kotlin PDF implementaciju.

Mala izmena za vežbu odbrane: dodati još jedno polje kroz `DeviceGuideDocument`,
mapu `exportDeviceGuide`, `GuideDocument.from` i crtež u `GuidePdfWriter`.

Reference: [Android PdfDocument](https://developer.android.com/reference/android/graphics/pdf/PdfDocument),
[Storage Access Framework](https://developer.android.com/training/data-storage/shared/documents-files),
[Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels).
