FROM postgres:15
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv curl && rm -rf /var/lib/apt/lists/*
RUN python3 -m venv /opt/patroni-venv && /opt/patroni-venv/bin/pip install --no-cache-dir 'patroni[zookeeper]==4.0.5' psycopg2-binary
ENV PATH="/opt/patroni-venv/bin:$PATH"
COPY postgres0.yml postgres1.yml /
USER postgres
ENTRYPOINT []
