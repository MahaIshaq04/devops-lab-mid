FROM python:3.13-slim

WORKDIR /app
COPY app.py receiver.py ./
COPY static ./static
COPY scripts ./scripts

RUN useradd --create-home --uid 10001 appuser \
    && mkdir -p /app/data \
    && chown -R appuser:appuser /app

USER appuser
EXPOSE 8000
ENV HOST=0.0.0.0 PORT=8000 DATABASE=/app/data/submissions.db
CMD ["python", "app.py"]
