# Estágio 1: build do site (Hugo, Go, Ruby e git ficam só aqui)
FROM hugomods/hugo:exts AS build

WORKDIR /src
COPY . .

RUN if [ ! -d "./static/admin" ] || [ -z "$(ls -A ./static/admin)" ]; then \
      echo "ERRO: Pasta admin vazia ou inexistente!"; \
      exit 1; \
    fi

RUN hugo --minify --environment production --baseURL https://nerdseverino.com.br/

# Estágio 2: runtime, só o HTML estático servido pelo nginx
FROM nginx:alpine
RUN apk upgrade --no-cache
COPY --from=build /src/public /usr/share/nginx/html

EXPOSE 80
