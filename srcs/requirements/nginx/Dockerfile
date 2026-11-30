FROM alpine:3.23
RUN apk add --no-cache nginx openssl
RUN mkdir -p /etc/nginx/ssl
RUN openssl req -x509 \
    -nodes \
    -days 365 \
    -newkey rsa:2048 \
    -keyout /etc/nginx/ssl/msafa.key \
    -out /etc/nginx/ssl/msafa.crt \
    -subj "/CN=msafa.42.fr"
COPY conf/nginx.conf /etc/nginx/http.d/default.conf
CMD ["nginx", "-g", "daemon off;"]