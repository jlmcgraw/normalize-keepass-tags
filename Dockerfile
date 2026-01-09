# ==== Base stage: install base dependencies ===========================================================================
FROM ubuntu:24.04 AS base

RUN groupadd -g 5000 normalize-keepass-tags \
  && useradd -d /home/normalize-keepass-tags -m -u 5000 -g 5000 normalize-keepass-tags

ENV PATH="/venv/bin:$PATH"

RUN mkdir /app && \
  chown normalize-keepass-tags:normalize-keepass-tags /app && \
  mkdir /venv && \
  chown normalize-keepass-tags:normalize-keepass-tags /venv && \
  mkdir /py-bin && \
  chown normalize-keepass-tags:normalize-keepass-tags /py-bin


# ==== Build stage: build the app ======================================================================================
FROM base AS build

USER normalize-keepass-tags
ENV UV_LINK_MODE=copy \
    UV_COMPILE_BYTECODE=1 \
    UV_PROJECT_ENVIRONMENT=/venv \
    UV_PYTHON_INSTALL_DIR=/py-bin

COPY --from=ghcr.io/astral-sh/uv:0.6.6 /uv /uvx /bin/
RUN uv python install 3.13 && \
    ln -s $(uv python find 3.13) /py-bin/python

WORKDIR /app

# This is so dumb, but uv won't build if the README isn't there
RUN touch /app/README.md

RUN --mount=type=bind,source=uv.lock,target=uv.lock \
    --mount=type=bind,source=pyproject.toml,target=pyproject.toml \
    --mount=type=bind,source=src/,target=src/ \
    uv sync \
        --locked \
        --no-dev \
        --no-editable


# ==== Final stage: copy venv and run ==================================================================================
FROM base AS final

ENV PATH="/venv/bin:/py-bin:$PATH"

COPY --from=build --chown=normalize-keepass-tags:normalize-keepass-tags /venv /venv
COPY --from=build --chown=normalize-keepass-tags:normalize-keepass-tags /py-bin /py-bin

# Smoke test!
RUN python -Ic 'import normalize_keepass_tags'
