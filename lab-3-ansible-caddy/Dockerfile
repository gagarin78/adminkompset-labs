FROM debian:12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates curl python3-apt python3-venv supervisor \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /tmp/lab-requirements.txt
RUN python3 -m venv /opt/lab-ansible \
    && /opt/lab-ansible/bin/pip install --no-cache-dir -r /tmp/lab-requirements.txt \
    && rm /tmp/lab-requirements.txt

ENV PATH="/opt/lab-ansible/bin:${PATH}"
WORKDIR /workspace
CMD ["/usr/bin/supervisord", "-n", "-c", "/etc/supervisor/supervisord.conf"]
