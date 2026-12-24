FROM golang:1.27@sha256:3e9fdd830830e9c6005d172aefd8a14aa1fd193c9975c6cb244b7810173f6d1a AS builder

WORKDIR /app

ENV GO111MODULE=on \
    CGO_ENABLED=0

COPY . .

RUN go mod tidy && go build -o preview-bot

FROM scratch AS final

ENV ASSETS_DIR=/

COPY --from=builder /app/preview-bot /preview-bot
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY *.md.tpl /

ENTRYPOINT ["/preview-bot"]
