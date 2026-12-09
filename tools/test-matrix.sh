#!/usr/bin/env bash
#
# Runs the PHPUnit matrix of .github/workflows/php.yml locally, in a Docker
# container per PHP version.
#
# Usage:
#   tools/test-matrix.sh                        # the whole matrix
#   tools/test-matrix.sh 8.3                    # one PHP version, both dependency sets
#   tools/test-matrix.sh 8.3 lowest             # one combination
#   tools/test-matrix.sh 8.3 lowest tests/Twig  # further arguments go to simple-phpunit
#
# Each combination gets its own vendor directory and composer.lock under
# var/docker/, so running the matrix leaves the checkout's own vendor/ and
# composer.lock untouched.

set -euo pipefail

cd "$(dirname "$0")/.."

PHP_VERSIONS=(8.2 8.3 8.4 8.5 8.6)
DEPENDENCY_VERSIONS=(lowest highest)

if [[ $# -ge 1 ]]; then
    PHP_VERSIONS=("$1")
    shift
fi

if [[ $# -ge 1 ]]; then
    DEPENDENCY_VERSIONS=("$1")
    shift
fi

PHPUNIT_ARGS=("$@")
if [[ ${#PHPUNIT_ARGS[@]} -eq 0 ]]; then
    PHPUNIT_ARGS=(-c phpunit.xml.dist)
fi

config_dir="tests/Functional/Fixtures/app/config"

mkdir -p var/docker/composer-cache

results=()
status=0

for php_version in "${PHP_VERSIONS[@]}"; do
    echo "==> Building PHP ${php_version} image"
    docker build \
        --build-arg "PHP_VERSION=${php_version}" \
        --tag "twigspreadsheetbundle-test:${php_version}" \
        tools/docker

    for dependency_versions in "${DEPENDENCY_VERSIONS[@]}"; do
        combination="php${php_version}-${dependency_versions}"
        work_dir="var/docker/${combination}"
        mkdir -p "${work_dir}/vendor" "${work_dir}/cache"

        if [[ ! -f "${work_dir}/composer.lock" && -f composer.lock ]]; then
            cp composer.lock "${work_dir}/composer.lock"
        fi
        touch "${work_dir}/composer.lock"

        rm -rf "${work_dir}/config"
        cp -R "${config_dir}" "${work_dir}/config"

        composer_flags=(--no-interaction --no-progress --prefer-dist)
        if [[ "${dependency_versions}" == "lowest" ]]; then
            composer_flags+=(--prefer-lowest --prefer-stable)
        fi

        echo "==> ${combination}"
        if docker run --rm \
            --user "$(id -u):$(id -g)" \
            --volume "${PWD}:/app" \
            --volume "${PWD}/${work_dir}/vendor:/app/vendor" \
            --volume "${PWD}/${work_dir}/composer.lock:/app/composer.lock" \
            --volume "${PWD}/${work_dir}/cache:/app/var/cache" \
            --tmpfs "/app/var/result:mode=0755,uid=$(id -u),gid=$(id -g)" \
            --volume "${PWD}/${work_dir}/config:/app/${config_dir}" \
            --volume "${PWD}/var/docker/composer-cache:/composer/cache" \
            --env HOME=/tmp \
            --env COMPOSER_HOME=/composer \
            --env COMPOSER_CACHE_DIR=/composer/cache \
            "twigspreadsheetbundle-test:${php_version}" \
            bash -c "composer update ${composer_flags[*]} && vendor/bin/simple-phpunit ${PHPUNIT_ARGS[*]}"
        then
            results+=("PASS ${combination}")
        else
            results+=("FAIL ${combination}")
            status=1
        fi
    done
done

echo
echo "==> Summary"
printf '%s\n' "${results[@]}"

exit "${status}"
