FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*
COPY watcher.py .
EXPOSE 8814
CMD ["uvicorn", "watcher:app", "--host", "0.0.0.0", "--port", "8814"]
