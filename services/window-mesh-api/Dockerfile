# Cloud Run / Modal style container (set PORT=8080).
FROM python:3.12-slim-bookworm

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends libgl1 \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY main.py .

ENV MESH_OUTPUT_DIR=/tmp/window_meshes
ENV PORT=8080

CMD sh -c 'uvicorn main:app --host 0.0.0.0 --port ${PORT}'
