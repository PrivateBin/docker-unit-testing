FROM alpine:3.25

LABEL maintainer="support@privatebin.org"

# dependency manifests of the PrivateBin repository, passed in as a named build context:
# --build-context privatebin=/path/to/PrivateBin
COPY --from=privatebin composer.json /tmp/
COPY --from=privatebin js/package.json js/package-lock.json /usr/local/lib/

ENV PATH=/usr/local/lib/node_modules/.bin:$PATH

RUN \
# Install dependencies
    apk add --no-cache composer php85 php85-dom php85-fileinfo \
        php85-gd php85-mbstring php85-pdo_sqlite php85-tokenizer php85-xml \
        php85-xmlwriter nodejs npm \
# Install npm modules, as locked in PrivateBin's js/package-lock.json
    && cd /usr/local/lib \
    && npm ci --no-audit --no-fund \
# Prune documentation, tests, type definitions and source maps from npm modules
    && find /usr/local/lib/node_modules -type d \( -name .github -o -name __tests__ \
        -o -name docs -o -name example -o -name examples -o -name test -o -name tests \) \
        -prune -exec rm -rf {} + \
    && find /usr/local/lib/node_modules -type f \( -iname '*.markdown' -o -iname '*.md' \
        -o -name '*.d.cts' -o -name '*.d.mts' -o -name '*.d.ts' -o -name '*.map' \
        -o -name .editorconfig -o -name .npmignore -o -name .travis.yml \) -delete \
# Install composer modules: PrivateBin's development requirements, plus the
# latest compatible Google Cloud Storage library, as done in PrivateBin's CI
    && cd /usr/local \
    && php -r '$c = json_decode(file_get_contents("/tmp/composer.json"), true); \
        file_put_contents("composer.json", json_encode(["require" => $c["require-dev"]]));' \
    && COMPOSER_ALLOW_SUPERUSER=1 composer require --no-interaction --no-progress \
        google/cloud-storage \
# cleanup to reduce the already large image size
    && apk del --no-cache composer npm \
    && rm -rf /bin/.cache \
        /root/.??* \
        /tmp/* \
        /usr/lib/node_modules/npm \
        /usr/local/composer.* \
        /var/log/*

# mark dirs as volumes that need to be writable, allows running the container --read-only
VOLUME /srv /tmp

COPY unit-test.sh /usr/local/bin/

WORKDIR /usr/local/bin

USER nobody

ENTRYPOINT ["unit-test.sh"]
