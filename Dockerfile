# ---- Base Image ----
FROM python:3.9-slim

# ---- System Dependencies ----
# OpenCV requires libgl1 and libglib2.0; clean up apt cache to keep image small
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender1 \
    && rm -rf /var/lib/apt/lists/*

# ---- Working Directory ----
WORKDIR /app

# ---- Install Python Dependencies ----
# Copy requirements first for better Docker layer caching
COPY requirements.txt .

# Install CPU-only PyTorch first (smaller image), then remaining deps
RUN pip install --no-cache-dir \
    torch torchvision --index-url https://download.pytorch.org/whl/cpu && \
    pip install --no-cache-dir -r requirements.txt

# ---- Copy Application Code ----
COPY . .

# ---- Expose Streamlit Port ----
EXPOSE 8501

# ---- Health Check ----
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8501/_stcore/health')" || exit 1

# ---- Run the App ----
# --server.address=0.0.0.0  → accessible from outside the container
# --server.enableCORS=false  → allow cross-origin when behind a reverse proxy
# --server.enableXsrfProtection=false → same reason
# --browser.gatherUsageStats=false → no telemetry
CMD ["streamlit", "run", "webcam.py", \
    "--server.port=8501", \
    "--server.address=0.0.0.0", \
    "--server.enableCORS=false", \
    "--server.enableXsrfProtection=false", \
    "--browser.gatherUsageStats=false"]