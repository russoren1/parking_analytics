FROM python:3.11-slim

# Python libraries for the data collection notebooks
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt \
    && python -m ipykernel install --name python3
