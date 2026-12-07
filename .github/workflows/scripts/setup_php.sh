#!/bin/bash
set -euo pipefail

version="$1"
case "$version" in
    8.2|8.3|8.4|8.5) ;;
    *) echo "[ERROR] Unsupported PHP version: $version" >&2; exit 1 ;;
esac

case "$(uname -s)" in
    Linux)
        . /etc/os-release
        keyring="$(mktemp)"
        curl --fail --silent --show-error --location \
            https://packages.sury.org/debsuryorg-archive-keyring.deb -o "$keyring"
        sudo dpkg -i "$keyring"
        rm -f "$keyring"
        printf 'Types: deb\nURIs: https://packages.sury.org/php/\nSuites: %s\nComponents: main\nSigned-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg\n' "$VERSION_CODENAME" \
            | sudo tee /etc/apt/sources.list.d/sury-php.sources > /dev/null
        sudo apt-get update -qq
        sudo apt-get install -y "php${version}-cli" "php${version}-dev" \
            "php${version}-common" "php${version}-xml" autoconf jq
        sudo update-alternatives --set php "/usr/bin/php${version}"
        sudo update-alternatives --set phpize "/usr/bin/phpize${version}"
        sudo update-alternatives --set php-config "/usr/bin/php-config${version}"
        php_home=/usr
        ;;
    Darwin)
        brew install "php@${version}" autoconf jq
        php_home="$(brew --prefix "php@${version}")"
        ;;
    *) echo "[ERROR] Unsupported platform" >&2; exit 1 ;;
esac

export PATH="$php_home/bin:$php_home/sbin:$PATH"
echo "$php_home/bin" >> "$GITHUB_PATH"
echo "$php_home/sbin" >> "$GITHUB_PATH"
echo "PHP_HOME=$php_home" >> "$GITHUB_ENV"
echo "TEST_PHP_EXECUTABLE=$php_home/bin/php" >> "$GITHUB_ENV"
php --version
phpize --version
php -r 'if (PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION !== $argv[1]
    || !extension_loaded("PDO") || !extension_loaded("json")) {
    fwrite(STDERR, "Incorrect PHP version or missing PDO/json extension\n"); exit(1);
}' "$version"
