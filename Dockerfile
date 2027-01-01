# build stage for ExactaPrep

FROM dhi.io/python:3.12-debian13-dev@sha256:5746fa9789e3cbaf49c232430646099d4121a4d8343db33a1d03ddbc6b3241cf AS builder

WORKDIR /app

COPY requirements.txt .

RUN python -m venv /opt/venv

RUN /opt/venv/bin/python -m pip install --no-cache-dir -r requirements.txt


# runtime stage for ExactaPrep

FROM dhi.io/python:3.12-debian13-runtime@sha256:fd93891d96c99db39486ecabe5e933d8d7c38e55d8264f4970eb033d3112ed11
WORKDIR /app
COPY --from=builder /opt/venv /opt/venv

COPY app.py catalogue.py portions.py /app/
COPY data/ /app/data
COPY templates/ /app/templates
COPY static/ /app/static


ENV PATH="/opt/venv/bin:$PATH"
ENV PYTHONDONTWRITEBYTECODE=1
ENV FLASK_DEBUG=0

VOLUME ["/tmp"]
EXPOSE 8000

ENTRYPOINT ["/opt/venv/bin/python"]
CMD ["-m", "gunicorn", \
 "--bind", "0.0.0.0:8000", "--workers", "1", "--worker-class", "sync", \
 "--access-logfile", "-", "--error-logfile", "-", "--worker-tmp-dir", "/tmp", \
 "--no-control-socket", "app:create_app()"]


