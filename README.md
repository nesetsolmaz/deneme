# Laravel ile Basit CRUD API — Adım Adım Notlar

Bu notlar, Laravel kullanarak hızlıca REST tarzı bir CRUD API kurmak için özet bir rehberdir. Örnek varlık: `Post` (alanlar: `title`, `body`).

## 1) Önkoşullar
* __PHP__: 8.1+ (Laravel 10/11 için)
* __Composer__: 2.x
* __Veritabanı__: MySQL/PostgreSQL/SQLite
* __Araçlar__: Postman veya cURL (test için)

## 2) Proje Oluşturma
```bash
composer create-project laravel/laravel blog-api
```

Geliştirme sunucusu:
```bash
php artisan serve
# http://127.0.0.1:8000
```

## 3) .env Veritabanı Ayarı
`blog-api/.env` içinde:
```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=blog_api
DB_USERNAME=root
DB_PASSWORD=secret
```
Veritabanını oluşturun ve bağlantıyı doğrulayın.

## 3.1) Hızlı cURL Testleri (Kurulum ve rotalar sonrası)
Base URL: `http://127.0.0.1:8000/api`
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

## 4) Model + Migration
```bash
php artisan make:model Post -m
```

`database/migrations/xxxx_xx_xx_create_posts_table.php`:
```php
public function up(): void
{
    Schema::create('posts', function (Blueprint $table) {
        $table->id();
        $table->string('title');
        $table->text('body')->nullable();
        $table->timestamps();
        // $table->softDeletes(); // İsterseniz yumuşak silme
    });
}
```

`app/Models/Post.php`:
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

## 5) Controller (Resource)
```bash
php artisan make:controller PostController --api
```

`app/Http/Controllers/PostController.php` (özet):
```php
class PostController extends Controller
{
    public function index()
    {
        return Post::latest()->paginate(10);
    }

    public function store(StorePostRequest $request)
    {
        $post = Post::create($request->validated());
        return response()->json($post, 201);
    }

    public function show(Post $post)
    {
        return $post;
    }

    public function update(UpdatePostRequest $request, Post $post)
    {
        $post->update($request->validated());
        return response()->json($post);
    }

    public function destroy(Post $post)
    {
        $post->delete();
        return response()->noContent();
    }
}
```

## 6) Form Request ile Doğrulama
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

## 7) API Rotaları
`routes/api.php` içine:
```php
use App\Http\Controllers\PostController;
Route::apiResource('posts', PostController::class);
```

## 8) (Opsiyonel) API Resource ile JSON Şekillendirme
```bash
php artisan make:resource PostResource
```

`app/Http/Resources/PostResource.php`:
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

Controller dönüşlerini şu şekilde güncelleyebilirsiniz:
```php
return PostResource::collection(Post::latest()->paginate(10));
return new PostResource($post);
```

## 9) Test Etme (cURL örnekleri)
Base URL: `http://127.0.0.1:8000/api`

Listeleme (paginate):
```bash
curl -s http://127.0.0.1:8000/api/posts
```

Oluşturma:
```bash
curl -s -X POST \
  -H "Content-Type: application/json" \
  -d '{"title":"Hello","body":"World"}' \
  http://127.0.0.1:8000/api/posts
```

Gösterme:
```bash
curl -s http://127.0.0.1:8000/api/posts/1
```

Güncelleme:
```bash
curl -s -X PUT \
  -H "Content-Type: application/json" \
  -d '{"title":"New Title"}' \
  http://127.0.0.1:8000/api/posts/1
```

Silme:
```bash
curl -s -X DELETE http://127.0.0.1:8000/api/posts/1 -I
```

## 10) Yaygın İpuçları
* __CORS__: `app/Http/Middleware/HandleCors.php` veya `config/cors.php` üzerinden açın.
* __Hata Yönetimi__: Doğrulama hataları otomatik 422 döner. Özel durumlar için `app/Exceptions/Handler.php` kullanın.
* __Soft Deletes__: `SoftDeletes` kullanıyorsanız, kalıcı silme için `forceDelete()` gerekir.
* __Auth (Opsiyonel)__: Hızlı token tabanlı auth için Laravel Sanctum.
```bash
composer require laravel/sanctum
php artisan vendor:publish --provider="Laravel\\Sanctum\\SanctumServiceProvider"
php artisan migrate
```

## 11) Hızlı Özet
1) Proje kur, `.env` ayarla, migrate et.
2) `Post` model + migration hazırla, `fillable` tanımla.
3) `PostController` (CRUD) + Form Requests (validasyon).
4) `routes/api.php` → `Route::apiResource('posts', PostController::class)`.
5) Test: cURL/Postman. Opsiyonel: `PostResource`, CORS, Sanctum.

Hazır! Basit bir CRUD API çalışır durumda olmalı.

