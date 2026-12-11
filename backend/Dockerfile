# 后端镜像：Coq 8.18（coqc / coqchk）+ Python 3.12 + FastAPI
FROM coqorg/coq:8.18

USER root
# 基础镜像默认 login shell 会重置 PATH，这里改回普通 shell
SHELL ["/bin/bash", "-c"]
RUN apt-get update \
    && apt-get install -y --no-install-recommends make curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# 使用 uv 安装独立的 Python 3.12，避免与系统 Python 版本绑定
COPY --from=ghcr.io/astral-sh/uv:0.5.11 /uv /usr/local/bin/uv
ENV UV_PYTHON_INSTALL_DIR=/opt/python UV_LINK_MODE=copy
RUN uv venv --python 3.12 /opt/venv
ENV PATH=/opt/venv/bin:/home/coq/.opam/4.13.1+flambda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ENTRYPOINT []

COPY backend/requirements.txt /tmp/requirements.txt
RUN uv pip install --python /opt/venv/bin/python -r /tmp/requirements.txt

WORKDIR /app
COPY Makefile /app/Makefile
COPY coq /app/coq
COPY verifier /app/verifier
COPY backend /app/backend

# 预先编译基础模块，缩短首次「运行定理编译」的等待
RUN coqc --version && make -C /app/coq smoke

ENV STACKPROOF_ROOT=/app \
    STACKPROOF_DATA=/app/data \
    STACKPROOF_PORT=13070
WORKDIR /app/backend
EXPOSE 13070
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "13070"]
