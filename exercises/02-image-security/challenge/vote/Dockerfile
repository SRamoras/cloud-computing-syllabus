FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ARG APP_VERSION
ENV APP_VERSION=${APP_VERSION}
USER 1000:1000
EXPOSE 8080

# Slim image, no curl: Python itself makes the request. /healthz does not check
# Redis, so an outage there does not mark this container unhealthy.
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/healthz')"]

CMD ["uvicorn", "vote.main:app", "--host", "0.0.0.0", "--port", "8080"]
