# Power BI Dashboard Kurulum Rehberi (Aşama 5)

Bu rehber dashboard'u adım adım kurmak için yazıldı. Bütün metrik tanımları SQL ve Python çalışmasıyla **aynı**:
yalnızca `delivered` siparişler, gelir = `order_items.price` (kargo hariç), müşteri = `customer_unique_id`.
Her adımın sonunda kontrol edilecek beklenen sayılar `sql/16_powerbi_validation.sql` dosyasında.

## 0. Ön koşullar

1. **Power BI Desktop** kurulumu: Microsoft Store'dan "Power BI Desktop" (önerilen, kendini günceller) ya da Microsoft'un indirme sayfasından. Yalnızca Windows'ta çalışır.
2. PostgreSQL sunucusu açık olmalı (sunucu servis değil, elle başlatılıyor):
   ```powershell
   & "C:\Program Files\PostgreSQL\19\bin\pg_ctl.exe" -D "$HOME\pgdata" status
   ```
3. `notebooks/04_customer_segmentation.ipynb` çalıştırılmış olmalı. Bu notebook `customer_rfm` tablosunu oluşturur.
4. View'lar oluşturulmalı (şifreyi psql sorar, sohbete yazılmaz):
   ```powershell
   cd $HOME\OneDrive\Desktop\Ecommerce-Analytics
   & "C:\Program Files\PostgreSQL\19\bin\psql.exe" -U postgres -h localhost -d ecommerce_db -f sql\15_powerbi_views.sql
   & "C:\Program Files\PostgreSQL\19\bin\psql.exe" -U postgres -h localhost -d ecommerce_db -f sql\16_powerbi_validation.sql
   ```
   Doğrulama dosyasının ilk sonucu şu olmalı: 96478 sipariş, 93358 müşteri, 13221498.11 gelir, 137.04 AOV. İkinci sonuçta iki sıfır görünmeli.

## 1. Veriyi alma (Get Data)

1. **Home > Get Data > PostgreSQL database** seçeneğini aç.
2. Server: `localhost:5432`, Database: `ecommerce_db`. **Data Connectivity mode: Import** seç. Veri küçük, Import hızlı çalışır ve DAX'ın tamamını destekler.
3. Kimlik bilgisi (credentials) ekranında **Database** sekmesini seç, kullanıcı `postgres` ve şifren. Şifre Power BI'ın kendi ayarlarında saklanır, `.pbix` dosyasına yazılmaz.
4. Navigator'da şu üç view'u işaretle: `public.vw_fact_sales`, `public.vw_dim_product`, `public.vw_dim_customer`. Ardından **Transform Data** ile Power Query'yi aç.

Bağlanırken SSL ya da şifreleme (encryption) hatası alırsan: yerel sunucuda SSL açık değil. **File > Options and settings > Data source settings** ekranında bu kaynağı seç, **Edit Permissions** altında "Encrypt connections" işaretini kaldır. Bu işlem yalnızca localhost için güvenli kabul edilir.

## 2. Power Query (veri hazırlama)

1. Tabloları yeniden adlandır: `fact_sales`, `dim_product`, `dim_customer`.
2. Veri tiplerini kontrol et:
   - `order_date` **Date** olmalı.
   - `price` ve `freight_value` **Fixed decimal number** olmalı. Para için ondalık hatası vermez.
   - `R`, `F`, `M`, `frequency`, `recency` **Whole number** olmalı.
3. Türkçe Windows'ta ondalık ayırıcı virgüldür. Veri veritabanından geldiği için sorun çıkmaz, sadece görüntü virgüllü olur.
4. **Close & Apply** ile kaydet.

Satır sayıları (sağ alttaki önizlemede ya da Data view'da) şöyle olmalı:
- `fact_sales`: 110.197 satır (teslim edilmiş siparişlerdeki ürün kalemleri)
- `dim_customer`: 93.358 satır
- `dim_product`: 32.951 satır

## 3. Tarih tablosu (Date table)

**Modeling > New table** ile şunu oluştur:

```DAX
Date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2016, 9, 1 ), DATE ( 2018, 10, 31 ) ),
    "Year", YEAR ( [Date] ),
    "Month Number", MONTH ( [Date] ),
    "Month", FORMAT ( [Date], "yyyy-MM" ),
    "Month Start", DATE ( YEAR ( [Date] ), MONTH ( [Date] ), 1 )
)
```

Ardından tabloyu seç ve **Mark as date table** ile `Date[Date]` sütununu işaretle. `DATEADD` gibi zaman zekâsı (time intelligence) fonksiyonları bunu gerektirir.

## 4. İlişkiler (star schema)

**Model view**'da aşağıdaki ilişkileri kur. Hepsi Many-to-one, single filter direction (tek yönlü filtre) olmalı:

| Tablo (many) | Sütun | Tablo (one) | Sütun |
|---|---|---|---|
| fact_sales | product_id | dim_product | product_id |
| fact_sales | customer_unique_id | dim_customer | customer_unique_id |
| fact_sales | order_date | Date | Date |

Neden star schema: ortada tek bir olgu tablosu (fact table) duruyor, çevresinde onu açıklayan boyut tabloları (dimension tables) var. Böylece filtreler hep boyuttan olguya doğru tek yönde akar ve fan-out (satır çoğalması) olmaz.

## 5. DAX ölçüleri (measures)

Ölçüleri `fact_sales` tablosunda oluştur. Düzenli kalması için istersen boş bir `_Measures` tablosu da açabilirsin.

```DAX
Total Revenue = SUM ( fact_sales[price] )

Total Orders = DISTINCTCOUNT ( fact_sales[order_id] )

Total Customers = DISTINCTCOUNT ( fact_sales[customer_unique_id] )

Average Order Value = DIVIDE ( [Total Revenue], [Total Orders] )

Orders Previous Month =
CALCULATE ( [Total Orders], DATEADD ( 'Date'[Date], -1, MONTH ) )

Monthly Order Growth % =
VAR Prev = [Orders Previous Month]
RETURN
    IF ( NOT ISBLANK ( Prev ), DIVIDE ( [Total Orders] - Prev, Prev ) )

Revenue Previous Month =
CALCULATE ( [Total Revenue], DATEADD ( 'Date'[Date], -1, MONTH ) )

Monthly Revenue Growth % =
VAR Prev = [Revenue Previous Month]
RETURN
    IF ( NOT ISBLANK ( Prev ), DIVIDE ( [Total Revenue] - Prev, Prev ) )

Revenue Share % =
DIVIDE ( [Total Revenue], CALCULATE ( [Total Revenue], ALLSELECTED () ) )

Customer Share % =
DIVIDE ( [Total Customers], CALCULATE ( [Total Customers], ALLSELECTED () ) )
```

Biçimlendirme (format): yüzde ölçülerini **Percentage** yap, 1 ondalık. Para ölçülerini 2 ondalıklı **Decimal** yap. Para birimi simgesi koyma, çünkü veri seti para birimini açıkça belirtmiyor.

Neden `DISTINCTCOUNT`: `fact_sales` tablosunda her satır bir ürün kalemi. Bir siparişte birden fazla kalem olabileceği için `COUNT` siparişleri fazla sayar (fan-out).

## 6. Sayfalar ve görseller (10 gösterge)

### Sayfa 1: Overview
| # | Gösterge | Görsel | Alanlar |
|---|---|---|---|
| 1 | Total Revenue | Card | [Total Revenue] |
| 2 | Total Orders | Card | [Total Orders] |
| 3 | Total Customers | Card | [Total Customers] |
| 4 | Average Order Value | Card | [Average Order Value] |
| 5 | Monthly Revenue | Line chart | X: Date[Month], Y: [Total Revenue] |
| 6 | Monthly Order Growth | Column chart | X: Date[Month], Y: [Monthly Order Growth %] |

- Monthly Revenue görselinde visual-level filter ile `Date[Month Start]` aralığını **2017-01-01 ile 2018-08-01** arasına ayarla. Bu, SQL ve Python'daki trend dönemiyle aynı.
- Monthly Order Growth görselinde aralığı **2017-02-01**'den başlat. Ocak 2017 önceki ay olan Aralık 2016'yla karşılaştırılır (yalnızca 1 sipariş) ve anlamsız bir sayı çıkar (+74.900%).
- Kartlar bütün dönemi gösterir (filtresiz). Bu yüzden toplamlar SQL'deki toplamlarla aynı olmalı.

### Sayfa 2: Products & Categories
| # | Gösterge | Görsel | Alanlar |
|---|---|---|---|
| 7 | Top 10 Products | Bar chart ya da Table | dim_product[product_id], dim_product[category], [Total Revenue]. Filters pane'de product_id için **Top N = 10, By value: Total Revenue** |
| 8 | Revenue by Category | Bar chart | dim_product[category], [Total Revenue], tooltip: [Revenue Share %] |

Veri setinde ürün adı yok. Ürünler id ve kategoriyle gösteriliyor, bunu görselin başlığında belirt. Uzun id'leri kısaltmak için Power Query'de ilk 8 karakterden bir sütun eklenebilir.

### Sayfa 3: Customers & Regions
| # | Gösterge | Görsel | Alanlar |
|---|---|---|---|
| 9 | Customer Segmentation | Clustered bar chart | dim_customer[segment], [Customer Share %] ve [Revenue Share %] |
| 10 | Regional Sales Performance | Bar chart (+ isteğe bağlı Filled map) | fact_sales[customer_state] ya da fact_sales[customer_region], [Total Revenue], [Total Orders], [Average Order Value] |

- Segment eşikleri analistin seçimi. Açıklaması `notebooks/04_customer_segmentation.ipynb` içinde. Görselin altına kısa bir not koy.
- Harita görselleri internet bağlantısı ve kuruluş ayarı gerektirebilir. Temel görsel olarak bar chart kullan.
- Slicer önerisi: Date[Year], fact_sales[customer_region], dim_product[category].

## 7. Doğrulama (beklenen değerler)

Filtresiz hâlde kartlar ve görseller şunları göstermeli. Kaynak: `sql/16_powerbi_validation.sql` ve önceki SQL dosyaları.

| Ölçü | Beklenen |
|---|---|
| Total Revenue | 13.221.498,11 |
| Total Orders | 96.478 |
| Total Customers | 93.358 |
| Average Order Value | 137,04 |
| En yüksek gelirli ay | 2017-11 (987.765,37) |
| Order growth 2017-11 | +62,8% |
| Order growth 2017-12 | -24,4% |
| En büyük kategori | health_beauty 1.233.131,72 (9,33%) |
| Gelire göre 1. ürün | bb50f2e2... (health_beauty) 63.560,00 |
| Segment "One-time - recent big" | 14.452 müşteri, 3.870.315,22 gelir |
| Southeast bölgesi | 8.648.409,57 (65,41%) |
| SP eyaleti | 5.067.633,16 (38,33%) |

Bir sayı tutmazsa önce ilişkileri, sonra filtreleri, sonra ölçünün `DISTINCTCOUNT` kullanıp kullanmadığını kontrol et.

## 8. Portföy için çıktılar

- Dosyayı `powerbi/ecommerce_dashboard.pbix` olarak kaydet. İçinde şifre yoktur ama verinin kopyası vardır. Olist verisi public olduğu için repoya koymak sorun değil, dosya boyutu yaklaşık birkaç on MB olabilir. Koymak istemezsen `.gitignore`'a ekle.
- Her sayfanın ekran görüntüsünü `reports/figures/dashboard_overview.png`, `dashboard_products.png` ve `dashboard_customers.png` olarak kaydet, sonra README'nin "Power BI Dashboard" bölümüne ekle.
- Commit'ten önce: `git status --short` çıktısında `.env` görünmemeli.
