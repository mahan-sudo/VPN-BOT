# Railway build: source is shipped as app.zip next to this file (Faoxima 1.3.5, already patched for Railway).
FROM php:8.2-fpm

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        nginx curl cron procps openssl unzip default-mysql-client \
        libzip-dev libpng-dev libjpeg-dev libfreetype6-dev libcurl4-openssl-dev \
        libxml2-dev libssh2-1-dev libssh2-1 libonig-dev libicu-dev \
    && docker-php-ext-configure gd --with-jpeg --with-freetype \
    && docker-php-ext-install -j"$(nproc)" mysqli pdo_mysql mbstring zip gd curl soap intl \
    && (pecl install ssh2-1.3.1 && docker-php-ext-enable ssh2 || echo "ssh2 build failed; continuing") \
    && (pecl install redis && docker-php-ext-enable redis || echo "redis build failed; continuing") \
    && rm -rf /var/lib/apt/lists/*

COPY app.zip /tmp/app.zip
WORKDIR /var/www/faoxima
RUN unzip -q /tmp/app.zip -d /var/www/faoxima && rm /tmp/app.zip \
    && cp docker/php/conf.d/faoxima.ini /usr/local/etc/php/conf.d/faoxima.ini \
    && cp docker/railway/pool.conf /usr/local/etc/php-fpm.d/zz-pool.conf \
    && cp docker/railway/nginx.conf /etc/nginx/nginx.conf.template \
    && cp docker/railway/start.sh /usr/local/bin/start.sh \
    && chmod +x /usr/local/bin/start.sh \
    && mkdir -p cron cronbot/.runtime logs storage/cache storage/restore \
    && chown -R www-data:www-data /var/www/faoxima

# nginx must not put :8080 in redirects (e.g. /panel -> /panel/)
RUN sed -i 's/server_tokens off;/server_tokens off;\n    absolute_redirect off;/' /etc/nginx/nginx.conf.template

# /panel (no trailing slash, as the bot sends it) must redirect without :8080
RUN sed -i 's|location = / { return 200|location = /panel { return 302 /panel/index.php; }\n        location = / { return 200|' /etc/nginx/nginx.conf.template \
    && grep -q 'location = /panel' /etc/nginx/nginx.conf.template

CMD ["/usr/local/bin/start.sh"]
