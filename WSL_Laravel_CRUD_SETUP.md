# Windows 11 + WSL (Ubuntu) ile Laravel Basit CRUD API Çalıştırma Rehberi

Bu rehber, SIFIR bir Windows 11 kurulumu sonrası WSL (Ubuntu) üzerinde Laravel tabanlı basit bir CRUD API’yi sorunsuz şekilde ayağa kaldırmanız için hazırlanmıştır. Adımlar Windows tarafındaki kurulumları ve WSL (Ubuntu) içindeki tüm bağımlılıkları kapsar.

Öneri: Performans ve uyumluluk için projeyi Linux dosya sisteminde (ör. `/home/<kullanıcı>`) tutun; `/mnt/c` altında çalıştırmayın.

---

## 0) Windows Ön Hazırlıklar
- Microsoft Store’dan “Windows Terminal” kurun (kolay WSL erişimi için önerilir).
- Sistem güncel olsun (Windows Update kontrolü).

## 1) WSL Kurulumu (Windows tarafı)
PowerShell’i Yönetici olarak açın ve WSL ile Ubuntu’yu kurun:
```powershell
wsl --install -d Ubuntu
```
Kurulum sonunda yeniden başlatmanız istenebilir. İlk açılışta Ubuntu kullanıcı adı ve parolası belirleyin.

- Yüklü dağıtımları görmek için:
```powershell
wsl -l -v
```
- Ubuntu’yu başlatmak için: Başlat menüsünden “Ubuntu”yu açın veya Windows Terminal’de Ubuntu sekmesini seçin.

## 2) Ubuntu İlk Güncelleme (WSL içinde)
Ubuntu terminalinde aşağıdaki komutları çalıştırın:
```bash
sudo apt update && sudo apt upgrade -y
```

## 3) PHP ve Gerekli Paketler (Laravel için)
Laravel için gereken PHP ve eklentileri, ayrıca yardımcı araçları kurun:
```bash
sudo apt install -y \
  php php-cli php-mbstring php-xml php-curl php-zip php-sqlite3 php-mysql \
  unzip curl git
```

## 4) Composer Kurulumu
Composer’ı indirip sistem genelinde kullanıma alın:
```bash
cd ~
php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"
php composer-setup.php
sudo mv composer.phar /usr/local/bin/composer
composer --version
```

## 5) Veritabanı Seçenekleri
İki basit yol: SQLite (en kolay) veya MySQL (klasik kurulum).

### 5.A) SQLite (Önerilen Kolay Yol)
- Ek servis gerektirmez. Laravel projesinde `database/database.sqlite` dosyası oluşturup `.env`’i SQLite’a göre ayarlayacaksınız. Ayrıntı 7. bölümde.

### 5.B) MySQL Sunucusu (İsteğe Bağlı)
```bash
sudo apt install -y mysql-server
sudo service mysql status   # servis çalışıyor mu bakın
```
Güvenli kurulum sihirbazı (root şifresi, test DB kapatma vs.):
```bash
sudo mysql_secure_installation
```
Örnek veritabanı ve kullanıcı oluşturma:
```bash
sudo mysql -u root -p
```
MySQL içinde (örnek):
```sql
CREATE DATABASE blog_api CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'blog_user'@'localhost' IDENTIFIED BY 'strong_password';
GRANT ALL PRIVILEGES ON blog_api.* TO 'blog_user'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```

## 6) Laravel Projesi Oluşturma (WSL içinde)
Projeyi Linux kullanıcı dizininizde oluşturun (performans için):
```bash
cd ~
composer create-project laravel/laravel blog-api
cd blog-api
```

## 7) .env Yapılandırması
Proje kökünde `.env` dosyasını düzenleyin:

### 7.A) SQLite ile
```bash
mkdir -p database
: > database/database.sqlite  # boş dosya oluştur
```
`.env` içinde şu şekilde ayarlayın:
```env
DB_CONNECTION=sqlite
DB_DATABASE=/home/<kullanıcı_adınız>/blog-api/database/database.sqlite
```
`<kullanıcı_adınız>` kısmını kendi Ubuntu kullanıcı adınızla değiştirin. Alternatif: Göreli yol da kullanılabilir ama mutlak yol genellikle daha nettir.

### 7.B) MySQL ile
`.env` içinde örnek ayarlar:
```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=blog_api
DB_USERNAME=blog_user
DB_PASSWORD=strong_password
```

## 8) CRUD Örneği İçin Tablo ve Model
Örnek varlık: `Post (title, body)`.
```bash
php artisan make:model Post -m
```
`database/migrations/<timestamp>_create_posts_table.php` dosyasında:
```php
Schema::create('posts', function (Blueprint $table) {
    $table->id();
    $table->string('title');
    $table->text('body')->nullable();
    $table->timestamps();
    // $table->softDeletes();
});
```
`app/Models/Post.php` dosyasında:
```php
class Post extends Model
{
    use HasFactory; // , SoftDeletes;
    protected $fillable = ['title', 'body'];
}
```
Migrasyonları çalıştırın:
```bash
php artisan migrate
```

## 9) Controller, Validasyon ve Rotalar
Controller (API resource):
```bash
php artisan make:controller PostController --api
```
Form Request’ler:
```bash
php artisan make:request StorePostRequest
php artisan make:request UpdatePostRequest
```
`app/Http/Requests/StorePostRequest.php`:
```php
public function rules(): array
{
    return [
        'title' => ['required','string','max:255'],
        'body'  => ['nullable','string'],
    ];
}
```
`app/Http/Requests/UpdatePostRequest.php`:
```php
public function rules(): array
{
    return [
        'title' => ['sometimes','required','string','max:255'],
        'body'  => ['nullable','string'],
    ];
}
```
`routes/api.php` içine:
```php
use App\Http\Controllers\PostController;
Route::apiResource('posts', PostController::class);
```

(İsteğe bağlı) Resource ile JSON biçimlendirme:
```bash
php artisan make:resource PostResource
```
Resource örneği (`app/Http/Resources/PostResource.php`):
```php
public function toArray($request)
{
    return [
        'id' => $this->id,
        'title' => $this->title,
        'body' => $this->body,
        'created_at' => $this->created_at?->toISOString(),
    ];
}
```
Controller dönüşlerini şöyle düzenleyebilirsiniz:
```php
return PostResource::collection(Post::latest()->paginate(10));
return new PostResource($post);
```

## 10) Uygulamayı Çalıştırma ve Erişim
Geliştirme sunucusunu başlatın:
```bash
php artisan serve
# Çıktı: http://127.0.0.1:8000
```
Windows tarafındaki tarayıcıda `http://127.0.0.1:8000` veya `http://localhost:8000` adresine erişebilirsiniz. `api` rotaları `http://127.0.0.1:8000/api/...` şeklindedir.

## 11) Hızlı cURL Testleri
Bash (Ubuntu/WSL) için:
```bash
# Liste
curl -s http://127.0.0.1:8000/api/posts

# Oluştur
curl -s -X POST -H "Content-Type: application/json" \
  -d '{"title":"Hello","body":"World"}' \
  http://127.0.0.1:8000/api/posts

# Göster
curl -s http://127.0.0.1:8000/api/posts/1

# Güncelle
curl -s -X PUT -H "Content-Type: application/json" \
  -d '{"title":"New Title"}' \
  http://127.0.0.1:8000/api/posts/1

# Sil
curl -s -X DELETE http://127.0.0.1:8000/api/posts/1 -I
```
PowerShell (Windows) için tırnak kaçışları farklı olabilir. Örn.:
```powershell
# Oluştur
curl -Method POST -Uri "http://127.0.0.1:8000/api/posts" \
  -Headers @{"Content-Type"="application/json"} \
  -Body '{"title":"Hello","body":"World"}'
```

## 12) Sık Karşılaşılan Sorunlar ve İpuçları
- **Proje Yolu Performansı**: Projeyi `/home/<kullanıcı>` altında tutun. `/mnt/c` altında PHP dosya erişimi yavaştır.
- **MySQL Servisi**: `sudo service mysql start` ile başlatın. Hata alırsanız `journalctl -u mysql` ile günlükleri inceleyin.
- **Port Çakışması**: `php artisan serve --port=8001` ile farklı port deneyin.
- **CORS**: `config/cors.php` üzerinden ayarlayın. Gerekirse `php artisan config:cache`.
- **.env Önbelleği**: Değişiklik sonrası `php artisan config:clear` ve `php artisan cache:clear`.
- **İzinler (SQLite)**: `database/database.sqlite` dosyası yazılabilir olmalı. Gerekirse:
  ```bash
  chmod 664 database/database.sqlite
  ```
- **Composer Hataları**: `composer diagnose` ile kontrol edin, `composer update` ile güncelleyin.

## 13) Opsiyonel Araçlar
- **Postman**: Koleksiyon oluşturarak istekleri yönetebilirsiniz.
- **Laravel Sanctum** (token tabanlı auth):
  ```bash
  composer require laravel/sanctum
  php artisan vendor:publish --provider="Laravel\\Sanctum\\SanctumServiceProvider"
  php artisan migrate
  ```
- **L5-Swagger** (OpenAPI dokümantasyonu): Otomatik API dokümantasyonu için eklenebilir.

---

Her adım tamamlandığında, `php artisan serve` ile uygulamayı başlatıp cURL ya da Postman üzerinden `http://127.0.0.1:8000/api/posts` uç noktalarını test edebilirsiniz.
