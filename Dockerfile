ARG PHP_VERSION=latest
FROM likesistemas/php:${PHP_VERSION}
ENV SHOW_ERRORS=true
ENV COMPOSER_INSTALL=true
ENV DB_MIGRATE=true
ENV DB_SEED=true
ENV COMPOSER_INSTALL_PARAMS=
RUN install-composer
RUN if command -v pecl >/dev/null 2>&1; then \
        if php -r 'exit(PHP_VERSION_ID < 80000 && PHP_VERSION_ID >= 70400 ? 0 : 1);' && [ "${XDEBUG_PACKAGE:-xdebug}" = "xdebug" ]; then \
            XDEBUG_PACKAGE=xdebug-2.9.0 install-xdebug; \
        else \
            install-xdebug; \
        fi; \
    else \
        install-xdebug || XDEBUG_URL="https://github.com/xdebug/xdebug/archive/61a5212380bbd6f4f173ac4b869ba43fc8f5168f.tar.gz" install-xdebug; \
    fi

RUN echo "memory_limit=-1" > $PHP_GLOBAL_CONFIG_PATH/99_memory-limit.ini

# Install pcov
RUN if command -v install-pecl-ext >/dev/null 2>&1; then \
        if command -v pecl >/dev/null 2>&1; then \
            install-pecl-ext pcov; \
        else \
            install-pecl-ext pcov "" "https://github.com/krakjoe/pcov/archive/3795c08561d69ca7f55f693492de59a65a6a182d.tar.gz" \
            && docker-php-ext-enable pcov; \
        fi; \
    else \
        pecl install pcov; \
    fi

# Install Oh My Zsh
RUN apt-get update && apt-get install -y procps vim wget
RUN sh -c "$(wget -O- https://github.com/deluan/zsh-in-docker/releases/download/v1.1.1/zsh-in-docker.sh)" -- \
    -t https://github.com/denysdovhan/spaceship-prompt \
    -a 'SPACESHIP_PROMPT_ADD_NEWLINE="false"' \
    -p git \
    -p https://github.com/zsh-users/zsh-autosuggestions \
    -p https://github.com/zsh-users/zsh-completions \
    -p https://github.com/zsh-users/zsh-history-substring-search \
    -p https://github.com/zsh-users/zsh-syntax-highlighting 

ENV SHELL /bin/zsh

ENV PATH="$PATH:/root/.composer/vendor/bin:/root/.config/composer/vendor/bin"
ENV COMPOSER_ALLOW_SUPERUSER=1

RUN composer global require friendsofphp/php-cs-fixer
RUN composer global require phpstan/phpstan
RUN composer global require "squizlabs/php_codesniffer=*"
RUN composer global require rector/rector
RUN composer global require symplify/easy-coding-standard

RUN PHP_CS_FIXER_IGNORE_ENV=1 php-cs-fixer --version && \
    phpstan -V && \
    phpcs -h && phpcbf -h \
    rector --version \
    ecs --version

RUN git config --global --add safe.directory /var/www/