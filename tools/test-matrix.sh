#!/usr/bin/env bash
#
# Runs the PHPUnit matrix of .github/workflows/php.yml locally, in a Docker
# container per PHP version.
#
# Usage:
#   tools/test-matrix.sh                        # the whole matrix
#   tools/test-matrix.sh 8.3                    # one PHP version, both dependency sets and the PDF libraries
#   tools/test-matrix.sh 8.3 lowest             # one combination
#   tools/test-matrix.sh 8.3 lowest tests/Twig  # further arguments go to simple-phpunit

set -euo pipefail

cd "$(dirname "$0")/.."

PHP_VERSIONS=(8.2 8.3 8.4 8.5 8.6)
DEPENDENCY_VERSIONS=(lowest highest)
PDF_LIBRARIES=("dompdf/dompdf" "mpdf/mpdf" "tecnickcom/tcpdf:^6.6")
CONFIG_DIR="tests/Functional/Fixtures/app/config"

mkdir -p var/docker/composer-cache

results=()
status=0

run_combination() {
    local php_version="$1"
    local dependencies="$2"
    local library="$3"
    shift 3

    local phpunit_args=(-c phpunit.xml.dist "$@")
    local combination="php${php_version}-${dependencies}"

    local install="composer update --no-interaction --no-progress --prefer-dist"
    if [[ "${dependencies}" == "lowest" ]]; then
        install+=" --prefer-lowest --prefer-stable"
    fi

    if [[ -n "${library}" ]]; then
        local name="${library//^/}"
        combination="php${php_version}-${name//[\/:]/-}"
        install+=" && COMPOSER_POLICY_ADVISORIES_BLOCK=0 composer require --dev --no-interaction --no-progress --prefer-dist '${library}'"
    fi

    local work_dir="var/docker/${combination}"

    echo "==> Building PHP ${php_version} image"
    docker build \
        --build-arg "PHP_VERSION=${php_version}" \
        --tag "twigspreadsheetbundle-test:${php_version}" \
        tools/docker

    mkdir -p "${work_dir}/vendor" "${work_dir}/cache"

    cp composer.json "${work_dir}/composer.json"
    if [[ ! -f "${work_dir}/composer.lock" && -f composer.lock ]]; then
        cp composer.lock "${work_dir}/composer.lock"
    fi
    touch "${work_dir}/composer.lock"

    mkdir -p "${work_dir}/config"
    cp -R "${CONFIG_DIR}/." "${work_dir}/config"

    echo "==> ${combination}"
    if docker run --rm \
        --user "$(id -u):$(id -g)" \
        --volume "${PWD}:/app" \
        --volume "${PWD}/${work_dir}/vendor:/app/vendor" \
        --volume "${PWD}/${work_dir}/composer.json:/app/composer.json" \
        --volume "${PWD}/${work_dir}/composer.lock:/app/composer.lock" \
        --volume "${PWD}/${work_dir}/cache:/app/var/cache" \
        --volume "${PWD}/${work_dir}/config:/app/${CONFIG_DIR}" \
        --volume "${PWD}/var/docker/composer-cache:/composer/cache" \
        --tmpfs "/app/var/result:mode=0755,uid=$(id -u),gid=$(id -g)" \
        --env HOME=/tmp \
        --env COMPOSER_HOME=/composer \
        --env COMPOSER_CACHE_DIR=/composer/cache \
        "twigspreadsheetbundle-test:${php_version}" \
        bash -c "${install} && vendor/bin/simple-phpunit ${phpunit_args[*]}"
    then
        results+=("PASS ${combination}")
    else
        results+=("FAIL ${combination}")
        status=1
    fi
}

if [[ $# -ge 2 ]]; then
    php_version="$1"
    dependencies="$2"
    shift 2
    run_combination "${php_version}" "${dependencies}" "" "$@"
else
    if [[ $# -ge 1 ]]; then
        PHP_VERSIONS=("$1")
    fi

    for php_version in "${PHP_VERSIONS[@]}"; do
        for dependencies in "${DEPENDENCY_VERSIONS[@]}"; do
            run_combination "${php_version}" "${dependencies}" ""
        done
    done

    for library in "${PDF_LIBRARIES[@]}"; do
        run_combination "${PHP_VERSIONS[0]}" highest "${library}" tests/Twig/Pdf
    done
fi

echo
echo "==> Summary"
printf '%s\n' "${results[@]}"

exit "${status}"
