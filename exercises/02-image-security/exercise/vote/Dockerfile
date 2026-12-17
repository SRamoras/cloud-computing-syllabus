FROM python:3.16.0a2-trixie

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ARG APP_VERSION
ENV APP_VERSION=${APP_VERSION}
USER 1000:1000
EXPOSE 8080

CMD ["uvicorn", "vote.main:app", "--host", "0.0.0.0", "--port", "8080"]