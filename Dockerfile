# build stage for ExactaPrep

FROM dhi.io/python:3.12-debian13-dev@sha256:3d7559804d59df0cd6aa9dd35624575ee238e8d9e873e442658930663281706d AS builder

WORKDIR /app

COPY requirements.txt .

RUN python -m venv /opt/venv

RUN /opt/venv/bin/python -m pip install --no-cache-dir -r requirements.txt


# runtime stage for ExactaPrep

FROM dhi.io/python:3.12-debian13-runtime@sha256:f15f781e36b500ea418b45873c1b93327b3adbea5b3e38abbe3987c9fd75ec27
WORKDIR /app
COPY --from=builder /opt/venv /opt/venv

COPY app.py catalogue.py portions.py /app/
COPY data/ /app/data
COPY templates/ /app/templates
COPY static/ /app/static


ENV PATH="/opt/venv/bin:$PATH"
ENV PYTHONDONTWRITEBYTECODE=1
ENV FLASK_DEBUG=0

EXPOSE 8000

ENTRYPOINT ["/opt/venv/bin/python"]
CMD ["-m", "gunicorn", \
 "--bind", "0.0.0.0:8000", "--workers", "1", "--worker-class", "sync", \
 "--access-logfile", "-", "--error-logfile", "-", "--worker-tmp-dir", "/tmp", \
 "--no-control-socket", "app:create_app()"]


