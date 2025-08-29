# Use official Python runtime as base image
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Environment variables set
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080

# system dependencies installation
RUN rm -f /etc/apt/apt.conf.d/docker-clean && \
    apt-get update && \
    apt-get install -y --no-install-recommends gcc libc6-dev curl && \
    rm -rf /var/lib/apt/lists/*


# requirements copied and Python dependencies installed
COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# application code copy
COPY app/ .

RUN useradd --create-home --shell /bin/bash appuser && \
    chown -R appuser:appuser /app
USER appuser

# checking health
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:$PORT/ || exit 1

# port exposing
EXPOSE $PORT

# gunicorn application running
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "4", "--timeout", "120", "main:app"]