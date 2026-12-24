# WinCleaner

**Windows 10 ve 11 için açık kaynak, şeffaf temizleyici.** Sadece yer kaplayan geçici dosyaları ve önbellekleri güvenle siler, sık kullanılan Windows ayarlarını tek tuşla yapar.

[English](README.md)

- **Exe yok.** Çalıştırmadan önce satır satır okuyabileceğin düz PowerShell.
- **İnternet erişimi yok, veri toplama yok.** Script hiçbir yere bağlanmaz. Koda bir ağ komutu eklenirse otomatik kontrol hata verir.
- **Önce tarar, onay vermeden silmez.** Hiçbir şey silinmeden önce her alanın ne kadar yer kapladığını görürsün.

## Kullanım

1. [Releases](../../releases) sayfasından son zip'i indir ve ayıkla.
2. `WinCleaner.bat` dosyasına çift tıkla ve yönetici iznini onayla. WinCleaner penceresi açılır.
   - İlk açılışta Windows, dosyanın internetten indirildiğini belirten bir uyarı da gösterir. WinCleaner bu işareti kendi dosyalarından kaldırır; sonraki açılışlarda yalnızca yönetici izni sorulur.
3. **Tara** düğmesine bas. Tarama hiçbir şeyi silmez.
4. Temizlemek istemediğin alanların işaretini kaldır, **Temizle** düğmesine bas ve onayla.

Pencere, Windows'un açık ya da koyu temasına uyar.

### Ayarlar sekmesi

Yeni format atılmış bir bilgisayar ya da Windows menülerinde ayar aramak istemeyenler için. Önerilen ayarlar işaretli gelir; istemediğinin işaretini kaldır ve **Seçilenleri uygula** düğmesine bas. Düğmeye basmadan hiçbir şey değişmez, haftalık temizlik ayarlara dokunmaz.

| Ayar | Önerilen |
|---|---|
| `msconfig` içinde konmuş işlemci veya bellek sınırını kaldır | ✓ |
| Dosya uzantılarını göster | ✓ |
| Masaüstüne "Bu bilgisayar" simgesini koy | ✓ |
| Dosya Gezgini "Bu bilgisayar" ile açılsın | ✓ |
| Yapışkan Tuşlar uyarısını kapat (5 kez Shift) | ✓ |
| Windows önerilerini, tanıtım uygulamalarını ve reklam kimliğini kapat | ✓ |
| Başlat aramasında internet sonuçlarını kapat | |
| Pano geçmişini aç (Win + V) | |
| Fare ivmesini kapat | |
| Xbox oyun kaydını kapat | |
| Koyu temayı aç | |
| Başlat düğmesini sola al (Windows 11) | |
| Görev çubuğuna "Görevi sonlandır" ekle (Windows 11 22H2 ve sonrası) | |
| Hızlı başlatmayı kapat | |

Eski değerler önce `%LOCALAPPDATA%\WinCleaner\settings-backup.json` dosyasına yazılır; **Geri al** tam olarak eski hâline döndürür. Tek istisna işlemci ve bellek sınırıdır: yalnızca kaldırılır, eski sınır günlüğe yazılır. Sınır yoksa Windows zaten tüm çekirdekleri kullanıyordur, hızlanacak bir şey yoktur. Bazı ayarlar yeniden başlatınca etkin olur.

### Haftalık otomatik temizlik

**Haftalık otomatik temizlik** kutusunu işaretle ve gün ile saati seç. Hepsi bu: Windows Görev Zamanlayıcı temizliği aynı seçimlerle arka planda, WinCleaner'ı açmana gerek kalmadan çalıştırır. Bilgisayar o saatte kapalıysa bir sonraki açılışta çalışır. İndirdiğin klasörü sonradan taşıyabilir ya da silebilirsin; haftalık temizlik `%LOCALAPPDATA%\WinCleaner` içindeki kendi kopyasını kullanır.

Konsolu mu tercih edersin? `app\WinCleaner-Console.bat` bir tablo gösterir ve temizlemeden önce `E/H` sorar.

Dil, Windows'un görüntü diline göre seçilir (Türkçe ya da İngilizce).

### Komut satırı seçenekleri

| Seçenek | Ne yapar |
|---|---|
| `-Tara` (`-Scan`) | Sadece tarar, hiçbir şey silmez |
| `-Evet` (`-Yes`) | Onay sormadan temizler |
| `-Advanced` | Gelişmiş alanları da çalıştırır (Windows bileşen deposu temizliği, uzun sürer) |
| `-Language tr` / `-Language en` | Dili zorla seçer |
| `-InstallSchedule` | Haftalık temizliği ekler (varsayılan Pazar 12:00, pencereden değiştirilebilir) |
| `-RemoveSchedule` | Haftalık temizliği kaldırır |

Örnek: `.\app\WinCleaner.ps1 -Tara`

### Ayar dosyası

WinCleaner'ın kendi ayarları ve günlük, indirme klasöründe değil `%LOCALAPPDATA%\WinCleaner` içinde tutulur. Pencere seçimlerini oraya kendiliğinden kaydeder. Elle düzenlemek istersen `settings.json` dosyası `Language`, `DisabledAreas` (alan kimlikleri `app/WinCleaner.Core.psm1` içinde), `ScheduleDay` ve `ScheduleTime` değerlerini kabul eder.

## Neler temizlenir

| Alan | Not |
|---|---|
| Kullanıcı ve Windows Temp klasörleri | Son 24 saatte değişen dosyalar atlanır |
| Windows Update indirme önbelleği | Güncelleme servisi kısa süre durdurulup yeniden başlatılır |
| Teslim İyileştirme önbelleği | Önce Windows komutuyla, kalanlar servis durdurularak silinir |
| Küçük resim ve simge önbelleği | Windows gerektiğinde yeniden oluşturur |
| DirectX gölgelendirici önbelleği | Oyunlar gerektiğinde yeniden oluşturur |
| Ekran kartı gölgelendirici önbelleği (NVIDIA, AMD) | Sürücü gerektiğinde yeniden oluşturur |
| Ekran kartı sürücü kurulum artıkları | `C:\NVIDIA`, `C:\AMD` ve NVIDIA indirme klasörünün içi |
| Edge, Chrome, Brave, Vivaldi, Opera, Firefox önbellekleri | Tarayıcı açıksa atlanır |
| Discord ve Microsoft Teams önbellekleri | Uygulama açıksa atlanır |
| Steam, Epic Games, Battle.net, EA app, Ubisoft Connect, Riot | Sadece platformun web önbelleği, günlükleri ve dökümleri. Oyunlara, kayıtlara, indirmelere ve gölgelendirici önbelleğine dokunulmaz. Platform açıksa atlanır |
| Çökme dökümleri ve hata raporları | |
| Eski Windows günlük dosyaları | Son 7 günün günlükleri korunur |
| Geri Dönüşüm Kutusu | Geri alınamaz |
| *Gelişmiş:* Windows bileşen deposu | `DISM /StartComponentCleanup` çalıştırır, sadece `-Advanced` ile |

## Asla dokunulmayanlar

Belgeler, İndirilenler, Masaüstü, oyunlar ve oyun kayıtları, şifreler, çerezler, tarayıcı geçmişi, yer imleri ve kurulu programlar. Temizlik sistem ayarlarını değiştirmez; bunlar yalnızca Ayarlar sekmesinde uyguladığında değişir.

## Güvenlik

- Kullanımdaki dosyalar zorla silinmez, atlanır.
- Junction ve sembolik bağlantıların içine girilmez, hedef klasörlerin dışına çıkılamaz.
- Sürücü kökleri ve profil klasörleri sabit bir yasak listesinde.
- Her temizlik `%LOCALAPPDATA%\WinCleaner\WinCleaner.log` dosyasına kaydedilir.

## İndirdiğin dosyayı doğrula

Her sürüm sayfasında zip'in SHA256 özeti yazar. PowerShell'de kontrol et:

```powershell
Get-FileHash .\WinCleaner.zip -Algorithm SHA256
```

Çıkan değer sürüm sayfasındakiyle aynı olmalı. Ayrıntılar için [SECURITY.md](SECURITY.md).

## Gereksinimler

Windows 10 veya 11 ve içinde hazır gelen Windows PowerShell 5.1. Ek kurulum gerekmez.

## Yol haritası

- [x] Türkçe ve İngilizce arayüz
- [x] Yeni alanlar: Brave, Opera, Vivaldi, Discord, Teams, ekran kartı önbellekleri ve kurulum artıkları, Windows günlükleri
- [x] İsteğe bağlı haftalık otomatik temizlik
- [x] Gelişmiş bölüm (varsayılan kapalı)
- [x] Onay kutuları, ilerleme çubuğu, açık/koyu tema ile pencereli arayüz
- [x] Ayarlar sekmesi: sık kullanılan Windows ayarları tek tuşla, geri alınabilir

## Lisans

[MIT](LICENSE)
