FROM python:3.12-slim-bookworm AS wheels

ARG LANGFLOW_VERSION=1.9.0

ENV DEBIAN_FRONTEND=noninteractive \
    PIP_DEFAULT_TIMEOUT=120 \
    PIP_RETRIES=20 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_ROOT_USER_ACTION=ignore

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        curl \
        gcc \
        git \
        libpq-dev \
    && rm -rf /var/lib/apt/lists/*

RUN python -m pip install --upgrade pip setuptools wheel \
    && python -m pip wheel --prefer-binary --wheel-dir /wheels "langflow==${LANGFLOW_VERSION}"

FROM python:3.12-slim-bookworm

ARG LANGFLOW_VERSION=1.9.0

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    DEBIAN_FRONTEND=noninteractive \
    PIP_DEFAULT_TIMEOUT=120 \
    PIP_RETRIES=20 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_ROOT_USER_ACTION=ignore \
    LANGFLOW_HOST=0.0.0.0 \
    LANGFLOW_PORT=7860 \
    LANGFLOW_AUTO_LOGIN=true \
    LANGFLOW_SKIP_AUTH_AUTO_LOGIN=true \
    LANGFLOW_SUPERUSER=langflow \
    LANGFLOW_SUPERUSER_PASSWORD=langflow

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        curl \
        git \
        libpq5 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=wheels /wheels /wheels

RUN python -m pip install --no-cache-dir --no-index --find-links=/wheels "langflow==${LANGFLOW_VERSION}" \
    && rm -rf /wheels

EXPOSE 7860

HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=5 \
    CMD curl -fsS "http://127.0.0.1:${LANGFLOW_PORT}/health_check" || exit 1

CMD ["sh", "-c", "langflow run --host ${LANGFLOW_HOST} --port ${LANGFLOW_PORT}"]
