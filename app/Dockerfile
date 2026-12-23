FROM alpine:3.21.3

ARG USER_NAME="Sunkanmi Sekoni"
ARG ASSESSMENT_DATE="2026-12-22"
ARG BUILD_SHA="local"

LABEL org.opencontainers.image.title="DevOps Intern Assessment"
LABEL org.opencontainers.image.description="Containerised NGINX application"

RUN apk add --no-cache nginx=1.26.3-r6

COPY --chown=nginx:nginx index.html /usr/share/nginx/html/index.html
COPY nginx.conf /etc/nginx/nginx.conf

RUN sed -i \
    -e "s|__USER_NAME__|${USER_NAME}|g" \
    -e "s|__ASSESSMENT_DATE__|${ASSESSMENT_DATE}|g" \
    -e "s|__BUILD_SHA__|${BUILD_SHA}|g" \
    /usr/share/nginx/html/index.html \
    && mkdir -p /tmp/client_temp /tmp/proxy_temp \
       /tmp/fastcgi_temp /tmp/uwsgi_temp /tmp/scgi_temp \
    && chown -R nginx:nginx /tmp/client_temp /tmp/proxy_temp \
       /tmp/fastcgi_temp /tmp/uwsgi_temp /tmp/scgi_temp

USER nginx

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1

CMD ["nginx", "-g", "daemon off;"]
