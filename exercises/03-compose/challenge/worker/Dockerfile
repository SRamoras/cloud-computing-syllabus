FROM golang:1.26-alpine AS build

WORKDIR /src

COPY go.mod go.sum ./

RUN go mod download

COPY . .

RUN CGO_ENABLED=0 go build -o /worker ./cmd/worker


FROM scratch
USER 1000:1000
COPY --from=build /worker /worker

ENTRYPOINT ["/worker"]