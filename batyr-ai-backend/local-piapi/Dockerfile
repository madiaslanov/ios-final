FROM python:3.10-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends libglib2.0-0 && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir fastapi uvicorn "opencv-python-headless==4.10.0.84"

COPY local_piapi.py .

EXPOSE 8090

CMD ["uvicorn", "local_piapi:app", "--host", "0.0.0.0", "--port", "8090"]
