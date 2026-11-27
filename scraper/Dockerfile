FROM python:3.11.12-slim

WORKDIR /app

RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y \
    ffmpeg \
    git \
    libxml2-dev \
    libxslt-dev \
    python3-dev \
    gcc \
    g++ \
    build-essential \
    default-mysql-client \
    && apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY pyproject.toml .
# The pinned Whisper revision still imports pkg_resources while building.
# Newer setuptools releases removed it, so use the last compatible series and
# reuse that environment instead of pip's temporary isolated build environment.
RUN pip install --no-cache-dir "setuptools<81" wheel && \
    pip install --no-cache-dir --no-build-isolation -e .

# Copy application code
COPY . .

# Keep container running for development
CMD ["tail", "-f", "/dev/null"]
