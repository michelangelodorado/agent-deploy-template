FROM python:3.13-slim
WORKDIR /app
COPY app/ ./app/
ENV PORT=10000
USER nobody
CMD ["python", "app/server.py"]
