#!/usr/bin/env bash
set -euo pipefail

# WSL (Ubuntu) üzerinde Laravel basit CRUD API için temel kurulum scripti
# - PHP + gerekli eklentiler
# - Composer
# - Laravel proje oluşturma
# - SQLite veritabanı ayarı
# - Migrasyon
# Not: Bu script WSL/Ubuntu bash içinde çalıştırılmalıdır. Windows PowerShell'de çalıştırmayın.

# =============================
# Kullanıcı ayarları (gerekirse değiştirin)
# =============================
PROJECT_NAME="blog-api"
PROJECT_DIR="$HOME/$PROJECT_NAME"
PHP_PACKAGES=(php php-cli php-mbstring php-xml php-curl php-zip php-sqlite3 php-mysql)
EXTRA_PACKAGES=(unzip curl git)

# SQLite yolu (mutlak yol önerilir)
SQLITE_DB_PATH="$PROJECT_DIR/database/database.sqlite"

# =============================
# Yardımcı Fonksiyonlar
# =============================
log() { echo -e "\033[1;32m[INFO]\033[0m $*"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $*"; }
err() { echo -e "\033[1;31m[ERR ]\033[0m $*"; }

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    return 1
  fi
}

# =============================
# 1) Güncelleme ve paketler
# =============================
log "Apt paket listeleri güncelleniyor..."
sudo apt update -y
log "Güncellemeler uygulanıyor (opsiyonel)..."
sudo apt upgrade -y || warn "Bazı paketler güncellenemedi; devam ediliyor."

log "PHP ve bağımlılıklar kuruluyor..."
sudo apt install -y "${PHP_PACKAGES[@]}" "${EXTRA_PACKAGES[@]}"

# =============================
# 2) Composer kurulumu (yoksa)
# =============================
if ! require_cmd composer; then
  log "Composer bulunamadı; kurulum yapılıyor..."
  cd "$HOME"
  php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"
  php composer-setup.php
  sudo mv composer.phar /usr/local/bin/composer
  rm -f composer-setup.php
else
  log "Composer zaten yüklü: $(composer --version)"
fi

# =============================
# 2.5) NVM (Node Version Manager) ve Node.js (LTS)
# =============================
# Neden? Birçok Laravel projesinde front-end derleme (Vite) için Node.js gerekir.
if ! command -v nvm >/dev/null 2>&1; then
  log "NVM kuruluyor..."
  # Resmi NVM kurulum scripti
  export NVM_VERSION="v0.39.7"
  curl -o- "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | bash

  # Geçerli kabuk oturumuna NVM'yi dahil et
  if [ -s "$HOME/.nvm/nvm.sh" ]; then
    # shellcheck disable=SC1090
    . "$HOME/.nvm/nvm.sh"
  fi
  if [ -s "$HOME/.bashrc" ]; then
    # bashrc içeriğini de yüklemeye çalış
    # shellcheck disable=SC1090
    . "$HOME/.bashrc"
  fi
else
  log "NVM zaten yüklü."
  # shellcheck disable=SC1090
  [ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh"
fi

if command -v nvm >/dev/null 2>&1; then
  log "Node.js (LTS) yükleniyor..."
  nvm install --lts
  nvm alias default 'lts/*'
  nvm use default
  log "Node: $(node -v), NPM: $(npm -v)"
else
  warn "NVM kabuk ortamına yüklenemedi. Yeni bir terminal açıp tekrar deneyin: 'source ~/.nvm/nvm.sh'"
fi

# =============================
# 3) Laravel projesi oluşturma
# =============================
if [ -d "$PROJECT_DIR" ]; then
  warn "Proje dizini zaten var: $PROJECT_DIR"
else
  log "Laravel projesi oluşturuluyor: $PROJECT_NAME"
  cd "$HOME"
  composer create-project laravel/laravel "$PROJECT_NAME"
fi

cd "$PROJECT_DIR"

# =============================
# 4) .env oluşturma (yoksa) ve APP_KEY
# =============================
if [ ! -f .env ]; then
  log ".env dosyası oluşturuluyor..."
  cp .env.example .env
fi

log "APP_KEY oluşturuluyor..."
php artisan key:generate || warn "APP_KEY oluşturma sırasında uyarı alındı."

# =============================
# 5) SQLite veritabanı ayarı (varsayılan)
# =============================
log "SQLite dosyası hazırlanıyor..."
mkdir -p "$PROJECT_DIR/database"
if [ ! -f "$SQLITE_DB_PATH" ]; then
  : > "$SQLITE_DB_PATH"
fi

# env ayarları: DB_CONNECTION ve DB_DATABASE
log ".env içinde SQLite ayarları yapılıyor..."
# DB_CONNECTION
if grep -q '^DB_CONNECTION=' .env; then
  sed -i 's/^DB_CONNECTION=.*/DB_CONNECTION=sqlite/' .env
else
  echo 'DB_CONNECTION=sqlite' >> .env
fi
# DB_DATABASE
if grep -q '^DB_DATABASE=' .env; then
  # sed delimetirleri için path'i kaçır
  ESCAPED_DB_PATH=$(printf '%s\n' "$SQLITE_DB_PATH" | sed 's:[\/&]:\\&:g')
  sed -i "s/^DB_DATABASE=.*/DB_DATABASE=$ESCAPED_DB_PATH/" .env
else
  echo "DB_DATABASE=$SQLITE_DB_PATH" >> .env
fi

# MySQL kullanmak isterseniz yukarıdaki SQLite bölümünü yorumlayıp aşağıdaki ayarları düzenleyin:
# sed -i 's/^DB_CONNECTION=.*/DB_CONNECTION=mysql/' .env
# sed -i 's/^DB_HOST=.*/DB_HOST=127.0.0.1/' .env
# sed -i 's/^DB_PORT=.*/DB_PORT=3306/' .env
# sed -i 's/^DB_DATABASE=.*/DB_DATABASE=blog_api/' .env
# sed -i 's/^DB_USERNAME=.*/DB_USERNAME=blog_user/' .env
# sed -i 's/^DB_PASSWORD=.*/DB_PASSWORD=strong_password/' .env

# =============================
# 6) Migrasyonlar
# =============================
log "Migrasyonlar çalıştırılıyor..."
php artisan migrate || {
  warn "Migrasyonlar başarısız oldu. Muhtemel neden: tablo veya bağlantı sorunu."
  warn "Lütfen .env ayarlarınızı kontrol edin ve tekrar deneyin."
  exit 1
}

# =============================
# 7) Bilgi ve sonraki adımlar
# =============================
cat <<'EOF'

============================================
Kurulum tamamlandı!

Uygulamayı başlatmak için:
  php artisan serve

Varsayılan adres:
  http://127.0.0.1:8000

Hızlı cURL testleri (Ubuntu/WSL Bash):
  curl -s http://127.0.0.1:8000/api/posts
  curl -s -X POST -H "Content-Type: application/json" \
    -d '{"title":"Hello","body":"World"}' \
    http://127.0.0.1:8000/api/posts
  curl -s http://127.0.0.1:8000/api/posts/1
  curl -s -X PUT -H "Content-Type: application/json" \
    -d '{"title":"New Title"}' \
    http://127.0.0.1:8000/api/posts/1
  curl -s -X DELETE http://127.0.0.1:8000/api/posts/1 -I

Notlar:
- Proje dizini: $PROJECT_DIR
- SQLite DB: $SQLITE_DB_PATH
- MySQL tercih edilecekse .env içindeki DB_* alanlarını güncelleyin ve mysql-servisini başlatın.
============================================
EOF
