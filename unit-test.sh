#!/bin/sh
[ ! -d /srv/tst ] && \
    echo "'tst' folder not found, are you sure you have attached your PrivateBin git repository as a volume to /srv?" 1>&2 && \
    exit 1

cp -r /srv /tmp/repo
[ -d /tmp/repo/js/node_modules ] && rm -rf /tmp/repo/js/node_modules
ln -s /usr/local/lib/node_modules /tmp/repo/js/node_modules
COMMAND="$1"
[ -n "$COMMAND" ] && shift

case "$COMMAND" in
    mocha)
        cd /tmp/repo/js && exec mocha -c "$@"
        ;;
    phpunit)
        cd /tmp/repo/tst && exec /usr/local/vendor/bin/phpunit --no-coverage --colors=always "$@"
        ;;
    "")
        # run mocha in background…
        cd /tmp/repo/js
        mocha -c > /tmp/mocha.out 2>&1 &
        MOCHA_PID=$!

        # …and phpunit in foreground
        cd /tmp/repo/tst
        /usr/local/vendor/bin/phpunit --no-coverage --colors=always
        PHPUNIT_STATUS=$?

        # present mocha results, when done
        wait $MOCHA_PID
        MOCHA_STATUS=$?
        cat /tmp/mocha.out

        # fail if either test suite failed
        [ $PHPUNIT_STATUS -eq 0 ] && [ $MOCHA_STATUS -eq 0 ]
        exit
        ;;
    */*)
        # only tool names, no paths
        ;;
    *)
        # any other tool installed from PrivateBin's js/package.json, i.e. eslint, jshint or nyc
        [ -x "/usr/local/lib/node_modules/.bin/$COMMAND" ] && cd /tmp/repo/js && exec "$COMMAND" "$@"
        ;;
esac

# only reached for unknown commands
echo "unknown command '$COMMAND', use 'mocha', 'phpunit', one of the JS tools (i.e. eslint, jshint or nyc) or none to run both" 1>&2
exit 1
