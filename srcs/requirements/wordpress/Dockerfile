FROM alpine:3.23
RUN apk add --no-cache php84 php84-fpm php84-mysqli \
 php84-phar php84-openssl mariadb-client php84-mbstring
RUN wget -O /usr/local/bin/wp \
https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
&& chmod +x /usr/local/bin/wp
COPY conf/www.conf /etc/php84/php-fpm.d/www.conf
COPY conf/php.ini /etc/php84/conf.d/99-inception.ini
COPY tools/setup.sh /usr/local/bin/setup.sh
RUN chmod +x /usr/local/bin/setup.sh
ENTRYPOINT ["/usr/local/bin/setup.sh"]